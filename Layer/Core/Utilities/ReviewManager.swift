import Foundation
import StoreKit
import SwiftUI

class ReviewManager {
    static let shared = ReviewManager()
    
    @AppStorage("outfitsGeneratedCount") private var outfitsGeneratedCount = 0
    @AppStorage("lastVersionPromptedForReview") private var lastVersionPromptedForReview = ""
    
    private init() {}
    
    func trackOutfitGeneration() {
        outfitsGeneratedCount += 1
        
        // Ask for review after 3 successful outfit generations
        if outfitsGeneratedCount == 3 {
            requestReviewIfAppropriate()
        }
        // Ask again at 15
        else if outfitsGeneratedCount == 15 {
            requestReviewIfAppropriate()
        }
    }
    
    private func requestReviewIfAppropriate() {
        // Get the current bundle version
        let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        
        // Don't ask multiple times for the same version
        guard currentVersion != lastVersionPromptedForReview else { return }
        
        // Use the new iOS 14+ Scene based API for requesting reviews
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { // Slight delay so it doesn't interrupt the immediate UI
            if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
                self.lastVersionPromptedForReview = currentVersion
            }
        }
    }
}
