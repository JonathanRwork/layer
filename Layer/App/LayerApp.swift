import SwiftUI
import UIKit
import FirebaseCore
import FirebaseAppCheck
import GoogleSignIn

class LayerAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        #if targetEnvironment(simulator)
        // Utilizes the debug provider token in simulator environments
        return AppCheckDebugProvider(app: app)
        #else
        // Utilizes App Attest for real physical devices to check device integrity
        return AppAttestProvider(app: app)
        #endif
    }
}

@main
struct LayerApp: App {
    init() {
        // Configure App Check before initializing FirebaseApp
        let providerFactory = LayerAppCheckProviderFactory()
        AppCheck.setAppCheckProviderFactory(providerFactory)
        
        FirebaseApp.configure()
        
        // Initialize StoreKit Subscriptions
        SubscriptionManager.shared.configure()
        
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = .clear
        
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
