import SwiftUI

struct LogoutDeleteCard: View {
    let wardrobeViewModel: WardrobeViewModel
    
    @Binding var displayName: String
    @Binding var password: String
    @Binding var headSensitivity: TemperatureSensitivity
    @Binding var armsSensitivity: TemperatureSensitivity
    @Binding var torsoSensitivity: TemperatureSensitivity
    @Binding var pelvisSensitivity: TemperatureSensitivity
    @Binding var legsSensitivity: TemperatureSensitivity
    @Binding var feetSensitivity: TemperatureSensitivity
    @Binding var outfitStylePreference: String
    @Binding var subscriptionModel: String
    
    @State private var showingLogoutAlert = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        VStack(spacing: 12) {
            SketchedLabel(
                title: "GEFAHRENZONE & VERWALTUNG".localized,
                iconName: "exclamationmark.triangle.fill",
                color: .red.opacity(0.8),
                size: 14,
                font: .system(size: 10, weight: .bold)
            )
            
            HStack(spacing: 12) {
                // Logout Button
                Button(action: {
                    hapticFeedback(.medium)
                    showingLogoutAlert = true
                }) {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.forward")
                        Text("Abmelden".localized)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                }
                
                // Delete Account Button
                Button(action: {
                    hapticFeedback(.heavy)
                    showingDeleteAlert = true
                }) {
                    HStack {
                        Image(systemName: "trash.fill")
                        Text("Konto löschen".localized)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red.opacity(0.3), lineWidth: 1)
                    )
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .red)
        .alert("Abmelden".localized, isPresented: $showingLogoutAlert) {
            Button("Abbrechen".localized, role: .cancel) { }
            Button("Abmelden".localized, role: .destructive) {
                logoutAction()
            }
        } message: {
            Text("Möchtest du dich wirklich abmelden? Deine Anmeldedaten werden zurückgesetzt.".localized)
        }
        .alert("Konto unwiderruflich löschen?".localized, isPresented: $showingDeleteAlert) {
            Button("Abbrechen".localized, role: .cancel) { }
            Button("Löschen".localized, role: .destructive) {
                deleteAccountAction()
            }
        } message: {
            Text("Dies setzt all deine persönlichen Einstellungen, Temperaturempfindlichkeiten und Premium-Modelle zurück. Diese Aktion kann nicht rückgängig gemacht werden.".localized)
        }
    }
    
     private func logoutAction() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        do {
            try AuthService.shared.logout()
            wardrobeViewModel.clearLocalData()
            displayName = "Jonathan"
            password = "password123"
        } catch {
            #if DEBUG
            print("Failed to sign out: \(error.localizedDescription)")
            #endif
        }
    }
    
    private func deleteAccountAction() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        Task {
            do {
                try await AuthService.shared.deleteAccount()
                wardrobeViewModel.clearLocalData()
                displayName = "Jonathan"
                password = "password123"
                outfitStylePreference = "Regular"
                subscriptionModel = "Pro"
                
                headSensitivity = .neutral
                armsSensitivity = .neutral
                torsoSensitivity = .neutral
                pelvisSensitivity = .neutral
                legsSensitivity = .neutral
                feetSensitivity = .neutral
            } catch {
                #if DEBUG
                print("Failed to delete account: \(error.localizedDescription)")
                #endif
            }
        }
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
