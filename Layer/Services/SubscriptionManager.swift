import Foundation
import StoreKit
import FirebaseAuth
import FirebaseFirestore
import FirebaseFunctions
import Combine

@MainActor
class SubscriptionManager: NSObject, ObservableObject {
    static let shared = SubscriptionManager()
    
    @Published var isPro: Bool = false
    @Published var isPlus: Bool = false
    @Published var products: [Product] = []
    @Published var isPurchasing: Bool = false
    @Published var purchaseError: Error?
    
    private var transactionListenerTask: Task<Void, Error>? = nil
    private var cancellables = Set<AnyCancellable>()
    
    private let productIDs = [
        "de.jbrapp.layer.subscription_monthly_plus",
        "de.jbrapp.layer.subscription_yearly_plus",
        "de.jbrapp.layer.subscription_monthly_pro",
        "de.jbrapp.layer.subscription_yearly_pro"
    ]
    
    private override init() {
        super.init()
        setupAuthObservation()
    }
    
    deinit {
        transactionListenerTask?.cancel()
    }
    
    private func setupAuthObservation() {
        // Observe FirebaseAuth user changes dynamically
        AuthService.shared.$currentUser
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                guard let self = self else { return }
                Task {
                    // Update user entitlement status based on current purchases when user logs in/out
                    await self.updateEntitlements()
                }
            }
            .store(in: &cancellables)
    }
    
    func configure() {
        // Start listening to transactions updates (StoreKit 2 transaction listener)
        transactionListenerTask = Task.detached(priority: .background) {
            for await result in StoreKit.Transaction.updates {
                await self.handleTransactionResult(result)
            }
        }
        
        // Fetch products and entitlements on start
        Task {
            await fetchProducts()
            await updateEntitlements()
        }
    }
    
    func fetchProducts() async {
        do {
            let fetchedProducts = try await Product.products(for: productIDs)
            self.products = fetchedProducts
            #if DEBUG
            print("Fetched products successfully: \(fetchedProducts.map { $0.id })")
            #endif
        } catch {
            #if DEBUG
            print("Failed to fetch products from App Store: \(error.localizedDescription)")
            #endif
        }
    }
    
    func product(for identifier: String) -> Product? {
        return products.first { $0.id == identifier }
    }
    
    // Purchase product
    func purchase(product: Product) async throws -> Bool {
        self.isPurchasing = true
        self.purchaseError = nil
        
        defer {
            self.isPurchasing = false
        }
        
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updateEntitlements()
                await transaction.finish()
                return isPro
            case .userCancelled:
                #if DEBUG
                print("User cancelled the purchase.")
                #endif
                return false
            case .pending:
                #if DEBUG
                print("Purchase is pending (e.g. Ask to Buy).")
                #endif
                return false
            @unknown default:
                return false
            }
        } catch {
            self.purchaseError = error
            throw error
        }
    }
    
    // Restore / Sync purchases
    func restorePurchases() async throws {
        self.isPurchasing = true
        self.purchaseError = nil
        
        defer {
            self.isPurchasing = false
        }
        
        do {
            try await AppStore.sync()
            await updateEntitlements()
        } catch {
            self.purchaseError = error
            throw error
        }
    }
    
    // Check if the transaction verification was successful
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
    
    private func handleTransactionResult(_ result: VerificationResult<StoreKit.Transaction>) async {
        do {
            let transaction = try checkVerified(result)
            await updateEntitlements()
            await transaction.finish()
        } catch {
            #if DEBUG
            print("Transaction verification failed: \(error.localizedDescription)")
            #endif
        }
    }
    
    // Dynamically update the active entitlements
    func updateEntitlements() async {
        var hasPro = false
        var hasPlus = false
        
        // Iterate through current active transactions
        for await result in StoreKit.Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                switch transaction.productID {
                case "de.jbrapp.layer.subscription_monthly_pro", "de.jbrapp.layer.subscription_yearly_pro":
                    hasPro = true
                case "de.jbrapp.layer.subscription_monthly_plus", "de.jbrapp.layer.subscription_yearly_plus":
                    hasPlus = true
                default:
                    break
                }
            } catch {
                #if DEBUG
                print("Failed to verify entitlement: \(error.localizedDescription)")
                #endif
            }
        }
        
        self.isPro = hasPro
        self.isPlus = hasPlus
        
        // Update user model state
        let model: String
        if hasPro {
            model = "Pro"
        } else if hasPlus {
            model = "Plus"
        } else {
            model = "Free"
        }
        UserDefaults.standard.set(model, forKey: "subscriptionModel")
        
        // Synchronise to Firestore user document securely via Cloud Function
        if let user = Auth.auth().currentUser {
            var base64Receipt = ""
            if let receiptURL = Bundle.main.appStoreReceiptURL,
               let receiptData = try? Data(contentsOf: receiptURL) {
                base64Receipt = receiptData.base64EncodedString()
            }
            
            let functions = Functions.functions()
            var parameters: [String: Any] = ["receiptData": base64Receipt]
            #if DEBUG
            parameters["debugTier"] = model // Pass the model we bought so emulator will bypass App Store verification
            parameters["devSecret"] = "layer_development_secret_2026" // Pass secure developer secret to bypass receipt verification on live project in debug builds
            #endif
            
            _ = try? await functions.httpsCallable("verifyAndSyncSubscription").call(parameters)
        }
    }
}
