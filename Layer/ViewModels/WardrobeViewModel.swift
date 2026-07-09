import Foundation
import UIKit
import Combine
import FirebaseFirestore
import FirebaseStorage
import FirebaseAuth

class WardrobeStorage {
    static let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    
    // In-memory cache for loaded images to boost performance and prevent redundant disk I/O on the main thread.
    private static let imageCache = NSCache<NSString, UIImage>()
    
    /// Validiert Dateinamen gegen Path Traversal Angriffe.
    /// Erlaubt nur UUID-Format mit .png Extension.
    private static func isValidImageName(_ name: String) -> Bool {
        // Kein leerer Name
        guard !name.isEmpty else { return false }
        // Keine Pfad-Separatoren (../ oder /)
        guard !name.contains("/"), !name.contains("\\"), !name.contains("..") else { return false }
        // Nur .png Dateien erlaubt
        guard name.hasSuffix(".png") else { return false }
        // Maximale Länge: UUID (36) + .png (4) = 40
        guard name.count <= 50 else { return false }
        return true
    }
    
    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat = 1024) -> UIImage {
        let size = image.size
        if size.width <= maxDimension && size.height <= maxDimension {
            return image
        }
        let aspectRatio = size.width / size.height
        var newSize = size
        if aspectRatio > 1 {
            newSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
        } else {
            newSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
        }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    static func saveImage(_ image: UIImage, withName name: String) -> Bool {
        guard isValidImageName(name) else { return false }
        let resizedImage = resizeImage(image)
        guard let data = resizedImage.pngData() else { return false }
        let fileURL = documentsDirectory.appendingPathComponent(name)
        do {
            try data.write(to: fileURL)
            // Cache the newly saved image in memory
            imageCache.setObject(resizedImage, forKey: name as NSString)
            return true
        } catch {
            #if DEBUG
            print("Failed to save image: \(error.localizedDescription)")
            #endif
            return false
        }
    }
    
    static func loadImage(named name: String) -> UIImage? {
        guard isValidImageName(name) else { return nil }
        
        // Return from cache if available
        if let cachedImage = imageCache.object(forKey: name as NSString) {
            return cachedImage
        }
        
        let fileURL = documentsDirectory.appendingPathComponent(name)
        if let image = UIImage(contentsOfFile: fileURL.path) {
            // Save to cache
            imageCache.setObject(image, forKey: name as NSString)
            return image
        }
        return nil
    }
    
    static func deleteImage(named name: String) {
        guard isValidImageName(name) else { return }
        
        // Remove from cache
        imageCache.removeObject(forKey: name as NSString)
        
        let fileURL = documentsDirectory.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: fileURL)
    }
}


@MainActor
class WardrobeViewModel: ObservableObject {
    @Published var clothingItems: [ClothingItem] = []
    @Published var limitErrorMessage: String? = nil
    
    private let filename = "wardrobe_items.json"
    private var dbListener: ListenerRegistration?
    private var cancellables = Set<AnyCancellable>()
    
    private var fileURL: URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent(filename)
    }
    
    init() {
        // Load local items first for offline-first instant loading
        loadItems()
        
        // Listen to Auth state changes and setup cloud syncing
        AuthService.shared.$currentUser
            .receive(on: RunLoop.main)
            .sink { [weak self] user in
                guard let self = self else { return }
                if let user = user {
                    self.setupCloudSync(for: user.uid)
                } else {
                    self.clearCloudSync()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Local Loading & Saving
    
    func loadItems() {
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            let decoded = try decoder.decode([ClothingItem].self, from: data)
            self.clothingItems = decoded
        } catch {
            #if DEBUG
            print("No saved wardrobe items found. Initializing empty wardrobe.")
            #endif
            self.clothingItems = []
            saveItems()
        }
    }
    
    func saveItems() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(clothingItems)
            try data.write(to: fileURL, options: [.atomicWrite, .completeFileProtection])
        } catch {
            #if DEBUG
            print("Failed to save wardrobe items: \(error.localizedDescription)")
            #endif
        }
    }
    
    // MARK: - Cloud Synchronization
    
    /// Tracks whether initial cloud merge has been completed to avoid duplicate syncs
    private var hasCompletedInitialSync = false
    
    private func setupCloudSync(for userId: String) {
        hasCompletedInitialSync = false
        dbListener?.remove()
        
        let wardrobeRef = Firestore.firestore().collection("users").document(userId).collection("wardrobe")
        
        dbListener = wardrobeRef.addSnapshotListener { [weak self] querySnapshot, error in
            guard let self = self else { return }
            if let error = error {
                #if DEBUG
                print("Error listening for wardrobe updates: \(error.localizedDescription)")
                #endif
                return
            }
            
            guard let documents = querySnapshot?.documents else { return }
            
            // Parse cloud items
            var cloudItems: [ClothingItem] = []
            for document in documents {
                let data = document.data()
                if let item = self.dictionaryToItem(data) {
                    cloudItems.append(item)
                }
            }
            
            // Count user's own items vs starter items
            let ownItems = cloudItems.filter { !($0.isSample ?? false) }
            let sampleItems = cloudItems.filter { $0.isSample ?? false }
            let ownCount = ownItems.count
            
            if ownCount >= 5 && !sampleItems.isEmpty {
                // User has 5 or more of their own items, delete all sample items from the cloud
                let db = Firestore.firestore()
                let batch = db.batch()
                
                for item in sampleItems {
                    let docRef = db.collection("users").document(userId).collection("wardrobe").document(item.id.uuidString)
                    batch.deleteDocument(docRef)
                }
                
                batch.commit { error in
                    if let error = error {
                        #if DEBUG
                        print("Error deleting sample items: \(error.localizedDescription)")
                        #endif
                    }
                }
                
                // Immediately remove sample items from our local array to avoid UI flash
                cloudItems.removeAll { $0.isSample ?? false }
            } else if ownCount == 0 && sampleItems.isEmpty && !UserDefaults.standard.bool(forKey: "starterInitialized_\(userId)") {
                // Brand new user: initialize starter items
                UserDefaults.standard.set(true, forKey: "starterInitialized_\(userId)")
                self.createStarterItems(userId: userId)
                return // The listener will fire again with the new items
            }
            
            if !self.hasCompletedInitialSync {
                // Initial sync: merge local items that don't exist in the cloud
                self.hasCompletedInitialSync = true
                self.mergeLocalItemsToCloud(localItems: self.clothingItems, cloudItems: cloudItems, userId: userId)
            }
            
            // Download missing images
            for item in cloudItems {
                if let imageName = item.imageName {
                    let fileURL = WardrobeStorage.documentsDirectory.appendingPathComponent(imageName)
                    if !FileManager.default.fileExists(atPath: fileURL.path) {
                        self.downloadImage(imageName: imageName, userId: userId)
                    }
                }
            }
            
            // Cloud is the source of truth – update local state
            // Keep local-only items that are currently merging so they don't disappear from UI
            let cloudIds = Set(cloudItems.map { $0.id })
            let localOnlyItems = self.clothingItems.filter { !cloudIds.contains($0.id) }
            self.clothingItems = cloudItems + localOnlyItems
            self.saveItems()
        }
    }
    
    private func clearCloudSync() {
        dbListener?.remove()
        dbListener = nil
        hasCompletedInitialSync = false
        loadItems()
    }
    
    /// Merges local-only items into the cloud (items that exist locally but not in Firestore)
    private func mergeLocalItemsToCloud(localItems: [ClothingItem], cloudItems: [ClothingItem], userId: String) {
        let cloudIds = Set(cloudItems.map { $0.id })
        let localOnlyItems = localItems.filter { !cloudIds.contains($0.id) }
        
        guard !localOnlyItems.isEmpty else { return }
        
        let wardrobeRef = Firestore.firestore().collection("users").document(userId).collection("wardrobe")
        
        for item in localOnlyItems {
            let docRef = wardrobeRef.document(item.id.uuidString)
            Task {
                do {
                    if let dict = self.itemToDictionary(item) {
                        try await docRef.setData(dict)
                    }
                    // Upload image if present
                    if let imageName = item.imageName {
                        let fileURL = WardrobeStorage.documentsDirectory.appendingPathComponent(imageName)
                        if FileManager.default.fileExists(atPath: fileURL.path),
                           let image = UIImage(contentsOfFile: fileURL.path) {
                            try await self.uploadImage(image, imageName: imageName, userId: userId)
                        }
                    }
                } catch {
                    #if DEBUG
                    print("Error merging local item to cloud: \(error.localizedDescription)")
                    #endif
                }
            }
        }
    }
    
    // MARK: - CRUD Operations
    
    func checkLimitsForAdding() -> String? {
        if SubscriptionManager.shared.isPro {
            return nil
        }
        
        let ownCount = clothingItems.filter { !($0.isSample ?? false) }.count
        let maxItems = SubscriptionManager.shared.isPlus ? 100 : 5
        if ownCount >= maxItems {
            return LanguageManager.shared.selectedLanguage == .english
                ? "You can have a maximum of \(maxItems) clothing items in your wardrobe. Upgrade to add more."
                : "Du kannst maximal \(maxItems) Kleidungsstücke in deiner Garderobe haben. Upgrade, um unendlich viele hinzuzufügen."
        }
        
        return nil
    }
    
    func addClothingItem(name: String, category: ClothingCategory, weatherType: WeatherSuitability, image: UIImage?, color: String? = nil, type: String? = nil, length: String? = nil, brand: String? = nil, pattern: String? = nil, tags: [String] = []) {
        self.limitErrorMessage = nil
        
        // Enforce limits
        if let limitError = checkLimitsForAdding() {
            self.limitErrorMessage = limitError
            return
        }
        
        guard RateLimiter.shared.isAllowed(action: "add_clothing", maxRequests: 30, perSeconds: 10) else {
            return
        }
        // Input-Validierung
        guard let validName = try? InputValidator.validateClothingName(name) else { return }
        
        // Increment limits count
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayString = formatter.string(from: Date())
        let lastDateString = UserDefaults.standard.string(forKey: "wardrobeAddLastDate") ?? ""
        var count = UserDefaults.standard.integer(forKey: "wardrobeAddCount_today")
        if lastDateString == todayString {
            count += 1
        } else {
            count = 1
        }
        UserDefaults.standard.set(todayString, forKey: "wardrobeAddLastDate")
        UserDefaults.standard.set(count, forKey: "wardrobeAddCount_today")
        let safeColor = color.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Farbe") }
        let safeType = type.flatMap { try? InputValidator.sanitizeText($0, maxLength: 100, fieldName: "Typ") }
        let safeLength = length.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Länge") }
        let safeBrand = brand.flatMap { try? InputValidator.sanitizeText($0, maxLength: 100, fieldName: "Marke") }
        let safePattern = pattern.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Muster") }
        let safeTags = tags.compactMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Tag") }
        var imageName: String? = nil
        let uniqueId = UUID()
        
        if let image = image {
            let nameForFile = "\(uniqueId.uuidString).png"
            if WardrobeStorage.saveImage(image, withName: nameForFile) {
                imageName = nameForFile
            }
        }
        
        let icon: String
        switch category {
        case .top: icon = "tshirt"
        case .bottom: icon = "figure.walk"
        case .shoes: icon = "shoeprints.fill"
        case .outerwear: icon = "snowflake"
        case .accessory: icon = "sparkles"
        default: icon = "tag"
        }
        
        let newItem = ClothingItem(
            id: uniqueId,
            name: validName,
            category: category,
            weatherType: weatherType,
            icon: icon,
            imageName: imageName,
            color: safeColor,
            type: safeType,
            length: safeLength,
            brand: safeBrand,
            pattern: safePattern,
            tags: safeTags
        )
        
        // Optimistic local update: sofort im UI sichtbar
        clothingItems.append(newItem)
        saveItems()
        
        if let user = AuthService.shared.currentUser {
            // Sync to Firestore via write batch to increment wardrobeCount (securing limits server-side)
            let db = Firestore.firestore()
            let batch = db.batch()
            
            let userRef = db.collection("users").document(user.uid)
            let itemDocRef = db.collection("users").document(user.uid).collection("wardrobe").document(newItem.id.uuidString)
            
            if let dict = itemToDictionary(newItem) {
                batch.setData(dict, forDocument: itemDocRef, merge: true)
            }
            
            // Increment overall wardrobeCount
            batch.updateData(["wardrobeCount": FieldValue.increment(Int64(1))], forDocument: userRef)
            
            batch.commit { error in
                if let error = error {
                    #if DEBUG
                    print("Failed to save clothing item batch: \(error.localizedDescription)")
                    #endif
                }
            }
            
            if let image = image, let nameForFile = imageName {
                Task {
                    do {
                        try await self.uploadImage(image, imageName: nameForFile, userId: user.uid)
                    } catch {
                        #if DEBUG
                        print("Failed to upload image: \(error.localizedDescription)")
                        #endif
                    }
                }
            }
        }
    }
    
    func updateClothingItem(id: UUID, name: String, category: ClothingCategory, weatherType: WeatherSuitability, color: String? = nil, type: String? = nil, length: String? = nil, brand: String? = nil, pattern: String? = nil, tags: [String] = []) {
        guard RateLimiter.shared.isAllowed(action: "update_clothing", maxRequests: 10, perSeconds: 10) else {
            return
        }
        // Input-Validierung
        guard let validName = try? InputValidator.validateClothingName(name) else { return }
        let safeColor = color.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Farbe") }
        let safeType = type.flatMap { try? InputValidator.sanitizeText($0, maxLength: 100, fieldName: "Typ") }
        let safeLength = length.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Länge") }
        let safeBrand = brand.flatMap { try? InputValidator.sanitizeText($0, maxLength: 100, fieldName: "Marke") }
        let safePattern = pattern.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Muster") }
        let safeTags = tags.compactMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Tag") }
        let icon: String
        switch category {
        case .top: icon = "tshirt"
        case .bottom: icon = "figure.walk"
        case .shoes: icon = "shoeprints.fill"
        case .outerwear: icon = "snowflake"
        case .accessory: icon = "sparkles"
        default: icon = "tag"
        }
        
        // Optimistic local update
        if let index = clothingItems.firstIndex(where: { $0.id == id }) {
            var updatedItem = clothingItems[index]
            updatedItem.name = validName
            updatedItem.category = category
            updatedItem.weatherType = weatherType
            updatedItem.color = safeColor
            updatedItem.type = safeType
            updatedItem.length = safeLength
            updatedItem.brand = safeBrand
            updatedItem.pattern = safePattern
            updatedItem.tags = safeTags
            updatedItem.icon = icon
            
            clothingItems[index] = updatedItem
            saveItems()
        }
        
        if let user = AuthService.shared.currentUser {
            // Sync update to Firestore
            let docRef = Firestore.firestore().collection("users").document(user.uid).collection("wardrobe").document(id.uuidString)
            
            let updates: [String: Any] = [
                "name": validName,
                "category": category.rawValue,
                "weatherType": weatherType.rawValue,
                "icon": icon,
                "color": safeColor as Any,
                "type": safeType as Any,
                "length": safeLength as Any,
                "brand": safeBrand as Any,
                "pattern": safePattern as Any,
                "tags": safeTags
            ]
            
            docRef.updateData(updates) { error in
                if let error = error {
                    #if DEBUG
                    print("Failed to update item in cloud: \(error.localizedDescription)")
                    #endif
                }
            }
        }
    }
    
    func deleteItem(_ item: ClothingItem) {
        guard RateLimiter.shared.isAllowed(action: "delete_clothing", maxRequests: 10, perSeconds: 10) else {
            return
        }
        // Optimistic local delete: sofort aus UI entfernen
        if let imageName = item.imageName {
            WardrobeStorage.deleteImage(named: imageName)
        }
        clothingItems.removeAll { $0.id == item.id }
        saveItems()
        
        if let user = AuthService.shared.currentUser {
            // Sync deletion to Firestore via write batch to decrement wardrobeCount (securing limits server-side)
            let db = Firestore.firestore()
            let batch = db.batch()
            
            let userRef = db.collection("users").document(user.uid)
            let docRef = db.collection("users").document(user.uid).collection("wardrobe").document(item.id.uuidString)
            
            batch.deleteDocument(docRef)
            batch.updateData(["wardrobeCount": FieldValue.increment(Int64(-1))], forDocument: userRef)
            
            batch.commit { error in
                if let error = error {
                    #if DEBUG
                    print("Failed to delete item batch: \(error.localizedDescription)")
                    #endif
                }
            }
            
            // Delete from Firebase Storage
            if let imageName = item.imageName {
                let storageRef = Storage.storage().reference().child("users/\(user.uid)/wardrobe/\(imageName)")
                Task {
                    try? await storageRef.delete()
                }
            }
        }
    }
    
    // MARK: - Image Upload & Download Helpers
    
    private func uploadImage(_ image: UIImage, imageName: String, userId: String) async throws {
        guard let imageData = image.pngData() else { return }
        let storageRef = Storage.storage().reference().child("users/\(userId)/wardrobe/\(imageName)")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/png"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        #if DEBUG
        print("Successfully uploaded image to Storage: \(imageName)")
        #endif
    }
    
    private func downloadImage(imageName: String, userId: String) {
        let storageRef = Storage.storage().reference().child("users/\(userId)/wardrobe/\(imageName)")
        let fileURL = WardrobeStorage.documentsDirectory.appendingPathComponent(imageName)
        
        storageRef.write(toFile: fileURL) { url, error in
            if let error = error {
                #if DEBUG
                print("Failed to download image: \(error.localizedDescription)")
                #endif
            } else {
                #if DEBUG
                print("Successfully downloaded image: \(imageName)")
                #endif
                // Post notification or trigger UI update
                DispatchQueue.main.async {
                    self.objectWillChange.send()
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    private func itemToDictionary(_ item: ClothingItem) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(item) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data, options: .allowFragments)) as? [String: Any]
    }
    
    private func dictionaryToItem(_ dict: [String: Any]) -> ClothingItem? {
        guard let data = try? JSONSerialization.data(withJSONObject: dict, options: []) else { return nil }
        return try? JSONDecoder().decode(ClothingItem.self, from: data)
    }
    
    func clearLocalData() {
        self.clothingItems = []
        try? FileManager.default.removeItem(at: fileURL)
        
        let docsDir = WardrobeStorage.documentsDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: docsDir, includingPropertiesForKeys: nil) {
            for file in files {
                if file.pathExtension == "png" {
                    try? FileManager.default.removeItem(at: file)
                }
            }
        }
        
        saveItems()
    }
    
    private func createStarterItems(userId: String) {
        let starterItems = [
            ClothingItem(name: "Blaue Jeans", category: .bottom, weatherType: .mild, icon: "👖", color: "Blau", isSample: true),
            ClothingItem(name: "Weißes T-Shirt", category: .top, weatherType: .hot, icon: "👕", color: "Weiß", isSample: true),
            ClothingItem(name: "Schwarzer Hoodie", category: .top, weatherType: .cold, icon: "jacket", color: "Schwarz", isSample: true),
            ClothingItem(name: "Winterjacke", category: .outerwear, weatherType: .freezing, icon: "snowflake", color: "Dunkelblau", isSample: true),
            ClothingItem(name: "Sneaker", category: .shoes, weatherType: .mild, icon: "shoeprints.fill", color: "Weiß", isSample: true)
        ]
        
        let db = Firestore.firestore()
        let batch = db.batch()
        let wardrobeRef = db.collection("users").document(userId).collection("wardrobe")
        
        for item in starterItems {
            let docRef = wardrobeRef.document(item.id.uuidString)
            if let dict = itemToDictionary(item) {
                batch.setData(dict, forDocument: docRef)
            }
        }
        
        batch.commit { error in
            if let error = error {
                #if DEBUG
                print("Failed to initialize starter items: \(error.localizedDescription)")
                #endif
            }
        }
    }
}
