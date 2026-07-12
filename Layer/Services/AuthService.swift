import Foundation
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import FirebaseStorage
import Combine
import GoogleSignIn

class AuthService: ObservableObject {
    @Published var currentUser: User?
    @Published var isLoading = true
    @Published var isOnboardingComplete = false
    
    private var authListenerHandle: AuthStateDidChangeListenerHandle?
    private var userListenerHandle: ListenerRegistration?
    private let db = Firestore.firestore()
    
    static let shared = AuthService()
    
    private init() {
        setupAuthListener()
        configureGoogleSignIn()
    }
    
    private func configureGoogleSignIn() {
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let dict = NSDictionary(contentsOfFile: path),
           let clientID = dict["CLIENT_ID"] as? String {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }
    }
    
    deinit {
        if let handle = authListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
        userListenerHandle?.remove()
    }
    
    private func setupAuthListener() {
        authListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self = self else { return }
            
            // Clean up old document listener
            self.userListenerHandle?.remove()
            
            DispatchQueue.main.async {
                self.currentUser = user
            }
            
            if let user = user {
                let docRef = self.db.collection("users").document(user.uid)
                self.userListenerHandle = docRef.addSnapshotListener { [weak self] snapshot, error in
                    guard let self = self else { return }
                    DispatchQueue.main.async {
                        if let data = snapshot?.data(),
                           let completed = data["isOnboardingComplete"] as? Bool {
                            self.isOnboardingComplete = completed
                        } else {
                            // Default to false for both guest and email users to enforce onboarding flow
                            self.isOnboardingComplete = false
                        }
                        self.isLoading = false
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.isOnboardingComplete = false
                    self.isLoading = false
                }
            }
        }
    }
    
    // MARK: - Auth Actions
    
    func login(email: String, password: String) async throws {
        // Brute-Force-Schutz: max 5 Login-Versuche pro Minute
        guard RateLimiter.shared.isAllowed(action: "auth_login", maxRequests: 5, perSeconds: 60) else {
            throw NSError(domain: "AuthService", code: 429, userInfo: [NSLocalizedDescriptionKey: "Zu viele Login-Versuche. Bitte warte einen Moment."])
        }
        _ = try await Auth.auth().signIn(withEmail: email, password: password)
    }
    
    func register(email: String, password: String, displayName: String) async throws {
        // Rate Limiting: max 3 Registrierungen pro 5 Minuten
        guard RateLimiter.shared.isAllowed(action: "auth_register", maxRequests: 3, perSeconds: 300) else {
            throw NSError(domain: "AuthService", code: 429, userInfo: [NSLocalizedDescriptionKey: "Zu viele Registrierungsversuche. Bitte warte einen Moment."])
        }
        let user: User
        if let currentUser = Auth.auth().currentUser, currentUser.isAnonymous {
            let credential = EmailAuthProvider.credential(withEmail: email, password: password)
            let result = try await currentUser.link(with: credential)
            user = result.user
        } else {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            user = result.user
        }
        
        // Update profile in Auth
        let changeRequest = user.createProfileChangeRequest()
        changeRequest.displayName = displayName
        try await changeRequest.commitChanges()
        
        // Create user document in Firestore
        try await syncUserProfile(uid: user.uid, displayName: displayName)
        
        // Automatically send email verification upon signup
        try? await user.sendEmailVerification()
    }
    
    func signInAnonymously() async throws {
        let result = try await Auth.auth().signInAnonymously()
        let user = result.user
        
        // Create user document in Firestore for guest
        try await syncUserProfile(uid: user.uid, displayName: "Gast")
    }
    
    @MainActor
    func signInWithGoogle(presenting: UIViewController) async throws {
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenting)
        
        guard let idToken = result.user.idToken?.tokenString else {
            throw NSError(domain: "AuthService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Google ID Token konnte nicht abgerufen werden."])
        }
        
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: result.user.accessToken.tokenString)
        let authResult = try await Auth.auth().signIn(with: credential)
        let user = authResult.user
        
        // Sync profile data to Firestore
        try await syncUserProfile(uid: user.uid, displayName: user.displayName ?? "Google-Nutzer")
    }
    
    func logout() throws {
        try Auth.auth().signOut()
    }
    
    func deleteAccount() async throws {
        guard let user = Auth.auth().currentUser else { return }
        let userId = user.uid
        
        // 1. Delete all Firestore subcollections and profile document
        await deleteUserFirestoreData(userId: userId)
        
        // 2. Delete all Storage files
        await deleteUserStorage(userId: userId)
        
        // 3. Delete user in Auth
        try await user.delete()
    }
    
    private func deleteUserFirestoreData(userId: String) async {
        // 1. Delete wardrobe collection
        let wardrobeRef = db.collection("users").document(userId).collection("wardrobe")
        do {
            let snapshot = try await wardrobeRef.getDocuments()
            for doc in snapshot.documents {
                try await doc.reference.delete()
            }
        } catch {
            #if DEBUG
            print("Failed to delete wardrobe documents: \(error.localizedDescription)")
            #endif
        }
        
        // 2. Delete locations collection
        let locationsRef = db.collection("users").document(userId).collection("locations")
        do {
            let snapshot = try await locationsRef.getDocuments()
            for doc in snapshot.documents {
                try await doc.reference.delete()
            }
        } catch {
            #if DEBUG
            print("Failed to delete locations documents: \(error.localizedDescription)")
            #endif
        }
        
        // 3. Delete user profile document
        try? await db.collection("users").document(userId).delete()
    }
    
    private func deleteUserStorage(userId: String) async {
        let storageRef = Storage.storage().reference().child("users/\(userId)/wardrobe")
        do {
            let result = try await storageRef.listAll()
            for item in result.items {
                try? await item.delete()
            }
        } catch {
            #if DEBUG
            print("Failed to list/delete storage files: \(error.localizedDescription)")
            #endif
        }
    }
    
    // MARK: - Firestore Sync
    
    func syncUserProfile(uid: String, displayName: String) async throws {
        let userDocRef = db.collection("users").document(uid)
        
        let profileData: [String: Any] = [
            "uid": uid,
            "displayName": displayName,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        try await userDocRef.setData(profileData, merge: true)
    }
    
    @MainActor
    func completeOnboarding() async throws {
        guard let user = currentUser else { return }
        let docRef = db.collection("users").document(user.uid)
        
        var displayName = user.displayName ?? "User"
        
        do {
            let snapshot = try await docRef.getDocument()
            if snapshot.exists, let existingName = snapshot.data()?["displayName"] as? String {
                displayName = existingName
            }
        } catch {
            #if DEBUG
            print("Failed to fetch existing user profile: \(error.localizedDescription)")
            #endif
        }
        
        let data: [String: Any] = [
            "uid": user.uid,
            "displayName": displayName,
            "isOnboardingComplete": true,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        try await docRef.setData(data, merge: true)
        self.isOnboardingComplete = true
    }
}
