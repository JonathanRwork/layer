import SwiftUI
import FirebaseAuth
import StoreKit

struct AccountView: View {
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    @ObservedObject var weatherViewModel: WeatherViewModel
    
    @State private var showingBodySensitivitySheet = false
    @State private var editingUsername = ""
    @State private var editingPassword = ""
    @State private var showingCredentialsForm = false
    
    enum Field {
        case username, password
    }
    @FocusState private var focusedField: Field?
    
    @StateObject private var languageManager = LanguageManager.shared
    
    @AppStorage("displayName") private var displayName: String = "Jonathan"
    // ⚠️ Passwörter werden NICHT lokal gespeichert – Firebase Auth verwaltet sie.
    @State private var passwordField: String = ""
    @AppStorage("outfitStylePreference") private var outfitStylePreference: String = "Regular"
    @AppStorage("subscriptionModel") private var subscriptionModel: String = "Pro"
    
    @State private var showingPaywall = false
    @State private var showingCustomerCenter = false
    
    @AppStorage("bodyTemp_headNeckShoulders") private var headSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_armsUnderarms") private var armsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_chestBackBelly") private var torsoSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_buttIntimate") private var pelvisSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_thighCalf") private var legsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_footSoleHeel") private var feetSensitivity: TemperatureSensitivity = .neutral
    
    private var profilePictureURL: URL {
        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return URL(string: "https://api.dicebear.com/9.x/shapes/png?seed=User")!
        }
        let encodedSeed = displayName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "User"
        return URL(string: "https://api.dicebear.com/9.x/shapes/png?seed=\(encodedSeed)")!
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Transparent background to let the global cross-dissolve gradient show through
                Color.clear
                    .ignoresSafeArea()
                
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            Color.clear
                                .frame(height: 1)
                                .id("top")
                            
                            // 1. Profile Header & Credentials Edit Card
                            ProfileHeaderView(
                                displayName: $displayName,
                                password: $passwordField,
                                subscriptionModel: $subscriptionModel,
                                showingCredentialsForm: $showingCredentialsForm,
                                editingUsername: $editingUsername,
                                editingPassword: $editingPassword,
                                focusedField: $focusedField
                            )
                            
                            // 1.2. Subscription models selector
                            SubscriptionModelsCard(
                                subscriptionModel: $subscriptionModel,
                                showingPaywall: $showingPaywall,
                                showingCustomerCenter: $showingCustomerCenter
                            )
                            
                            // 1.3. Outfit Style Preferences
                            OutfitStylePreferencesCard(outfitStylePreference: $outfitStylePreference)
                            
                            // 1.4. Language Selection Card
                            languageSelectionCard
                            
                            // 1.5. Body Sensitivity Settings
                            BodySensitivityCard(
                                showingBodySensitivitySheet: $showingBodySensitivitySheet,
                                headSensitivity: headSensitivity,
                                armsSensitivity: armsSensitivity,
                                torsoSensitivity: torsoSensitivity,
                                pelvisSensitivity: pelvisSensitivity,
                                legsSensitivity: legsSensitivity,
                                feetSensitivity: feetSensitivity
                            )
                            
                            // 3. Wardrobe Analysis Section (Patterns, Suitability, Colors)
                            WardrobeAnalysisSection(wardrobeViewModel: wardrobeViewModel)
                            
                            // 3.8. Legal section
                            legalSectionCard
                            
                            // 3.9. Logout & Delete account actions
                            LogoutDeleteCard(
                                wardrobeViewModel: wardrobeViewModel,
                                displayName: $displayName,
                                password: $passwordField,
                                headSensitivity: $headSensitivity,
                                armsSensitivity: $armsSensitivity,
                                torsoSensitivity: $torsoSensitivity,
                                pelvisSensitivity: $pelvisSensitivity,
                                legsSensitivity: $legsSensitivity,
                                feetSensitivity: $feetSensitivity,
                                outfitStylePreference: $outfitStylePreference,
                                subscriptionModel: $subscriptionModel
                            )
                            
                            // 4. Quick Actions/Info
                            infoDisclaimerCard
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ScrollToTop"))) { notification in
                        if let tab = notification.object as? Int, tab == 3 {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                proxy.scrollTo("top", anchor: .top)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Mein Account".localized)
            .navigationBarTitleDisplayMode(.inline)
            .clearHostingBackground()
            .sheet(isPresented: $showingBodySensitivitySheet) {
                BodySensitivitySettingsView()
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingPaywall) {
                CustomPaywallView()
            }
            .manageSubscriptionsSheet(isPresented: $showingCustomerCenter)
            .onAppear {
                if let user = AuthService.shared.currentUser, let name = user.displayName {
                    displayName = name
                }
                
                // Automatically reload user status from Firebase to check if email was verified in the background
                Task {
                    do {
                        try await AuthService.shared.currentUser?.reload()
                        // Force UI refresh by re-assigning the current user
                        AuthService.shared.currentUser = Auth.auth().currentUser
                    } catch {
                        print("Failed to auto-reload user: \(error.localizedDescription)")
                    }
                }
            }
        }
        .clearHostingBackground()
        .preferredColorScheme(.dark)
    }

    // MARK: - Remaining UI Cards
    
    private var languageSelectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SketchedLabel(
                title: "Sprache".localized, 
                iconName: "globe", 
                color: .blue, 
                size: 14, 
                font: .system(size: 10, weight: .bold)
            )
            
            HStack(spacing: 12) {
                ForEach(Language.allCases) { lang in
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                            languageManager.selectedLanguage = lang
                        }
                    }) {
                        Text(lang.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(languageManager.selectedLanguage == lang ? .black : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(languageManager.selectedLanguage == lang ? Color.blue : Color.white.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(languageManager.selectedLanguage == lang ? Color.blue : Color.white.opacity(0.15), lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(.premiumScale)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .blue)
    }
    
    private var legalSectionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SketchedLabel(title: "RECHTLICHES & INFORMATIONEN".localized, iconName: "doc.plaintext.fill", color: .white.opacity(0.5), size: 14, font: .system(size: 10, weight: .bold))
            
            HStack {
                Link(destination: URL(string: "https://www.jbrapp.de/layer/datenschutz.html?v=2")!) {
                    Text("Datenschutzerklärung".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                }
                Spacer()
                Link(destination: URL(string: "https://www.jbrapp.de/layer/agb.html?v=2")!) {
                    Text("Nutzungsbedingungen (AGB)".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                }
            }
            .padding(.top, 4)
            
            HStack {
                Link(destination: URL(string: "https://www.jbrapp.de/layer/")!) {
                    Text("Impressum".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                }
                Spacer()
                Link(destination: URL(string: "https://open-meteo.com/")!) {
                    Text("Wetterdaten von Open-Meteo.com")
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .gray)
    }
    
    private var infoDisclaimerCard: some View {
        VStack(spacing: 8) {
            SketchedIcon(name: "checkmark.seal.fill", color: .blue, size: 32)
            
            Text("Elite Wetter & Garderobe V1.1".localized)
                .font(.system(size: 15, weight: .bold))
            
            Text("Entwickelt für reibungslose SwiftUI & AI-Outfitempfehlungen. Alle Daten werden lokal gespeichert und über eine sichere Verbindung verarbeitet.".localized)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .sketchedCard(padding: 16, accentColor: .white)
    }
}
