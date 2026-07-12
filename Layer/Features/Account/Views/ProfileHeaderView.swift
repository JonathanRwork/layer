import SwiftUI
import FirebaseAuth

struct ProfileHeaderView: View {
    @Binding var displayName: String
    @Binding var password: String
    @Binding var subscriptionModel: String
    @Binding var showingCredentialsForm: Bool
    @Binding var editingUsername: String
    @Binding var editingPassword: String
    @FocusState.Binding var focusedField: AccountView.Field?
    
    @State private var verificationSent = false
    @State private var verificationError: String? = nil
    @State private var isReloading = false
    
    private var profilePictureURL: URL {
        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return URL(string: "https://api.dicebear.com/9.x/shapes/png?seed=User")!
        }
        let encodedSeed = displayName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "User"
        return URL(string: "https://api.dicebear.com/9.x/shapes/png?seed=\(encodedSeed)")!
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Profile Header Card
            HStack(spacing: 16) {
                AsyncImage(url: profilePictureURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 70, height: 70)
                            .clipShape(Circle())
                    default:
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 70, height: 70)
                            
                            Text(displayName.prefix(2).uppercased())
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                    }
                }
                .shadow(color: .purple.opacity(0.3), radius: 8, x: 0, y: 4)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(displayName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    
                    if let user = Auth.auth().currentUser {
                        if user.isAnonymous {
                            Text("Gast-Konto (nicht registriert)".localized)
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        } else {
                            if let email = user.email {
                                Text(email)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            
                            HStack(spacing: 6) {
                                if user.isEmailVerified {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(.green)
                                        .font(.system(size: 11))
                                    Text("E-Mail verifiziert".localized)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(.green)
                                } else {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                        .font(.system(size: 11))
                                    Text("E-Mail nicht verifiziert".localized)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(.orange)
                                    
                                    if verificationSent {
                                        Text("Gesendet".localized)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.green)
                                    } else {
                                        Button {
                                            hapticFeedback(.medium)
                                            verificationError = nil
                                            Task {
                                                do {
                                                    try await user.sendEmailVerification()
                                                    withAnimation {
                                                        verificationSent = true
                                                    }
                                                } catch {
                                                    verificationError = error.localizedDescription
                                                }
                                            }
                                        } label: {
                                            Text("Senden".localized)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.blue)
                                                .underline()
                                        }
                                    }
                                    
                                    Button {
                                        hapticFeedback(.light)
                                        isReloading = true
                                        Task {
                                            do {
                                                try await user.reload()
                                                // Trigger UI updates
                                                AuthService.shared.currentUser = Auth.auth().currentUser
                                            } catch {
                                                print("Reload user failed: \(error.localizedDescription)")
                                            }
                                            isReloading = false
                                        }
                                    } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.system(size: 10))
                                            .foregroundColor(.blue)
                                            .rotationEffect(.degrees(isReloading ? 360 : 0))
                                            .animation(isReloading ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: isReloading)
                                    }
                                }
                            }
                            
                            if let errorMsg = verificationError {
                                Text(errorMsg)
                                    .font(.system(size: 10))
                                    .foregroundColor(.red)
                                    .padding(.top, 2)
                            } else if verificationSent {
                                Text("Verifizierungs-E-Mail gesendet! Bitte prüfe dein Postfach.".localized)
                                    .font(.system(size: 10))
                                    .foregroundColor(.green)
                                    .padding(.top, 2)
                            }
                        }
                    }
                    
                    Text("\(subscriptionModel)-" + "Mitglied".localized)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.yellow)
                        .padding(.top, 2)
                    
                    Button {
                        hapticFeedback(.light)
                        editingUsername = displayName
                        editingPassword = ""  // Passwort nie vorausfüllen
                        withAnimation {
                            showingCredentialsForm.toggle()
                        }
                    } label: {
                        Text("Zugangsdaten bearbeiten".localized)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.blue)
                            .padding(.top, 4)
                    }
                }
                
                Spacer()
            }
            .sketchedCard(padding: 16, accentColor: .purple)
            
            // Credentials form
            if showingCredentialsForm {
                VStack(alignment: .leading, spacing: 12) {
                    SketchedLabel(title: "ZUGANGSDATEN ÄNDERN".localized, iconName: "pencil", color: .blue, size: 14, font: .system(size: 10, weight: .bold))
                    
                    Text("Benutzername".localized)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    
                    TextField("Benutzername".localized, text: $editingUsername)
                        .focused($focusedField, equals: .username)
                        .textFieldStyle(.roundedBorder)
                        .premiumFocusGlow(isFocused: focusedField == .username, color: .blue)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    
                    Text("Passwort".localized)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    
                    SecureField("Passwort".localized, text: $editingPassword)
                        .focused($focusedField, equals: .password)
                        .textFieldStyle(.roundedBorder)
                        .premiumFocusGlow(isFocused: focusedField == .password, color: .blue)
                    
                    HStack {
                        Button {
                            hapticFeedback(.light)
                            withAnimation {
                                showingCredentialsForm = false
                            }
                        } label: {
                            Text("Abbrechen".localized)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white.opacity(0.6))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.08))
                                .cornerRadius(10)
                        }
                        .buttonStyle(.premiumScale)
                        
                        Spacer()
                        
                        Button {
                            hapticFeedback(.medium)
                            let targetName = editingUsername
                            let targetPassword = editingPassword
                            
                            // Passwort wird NICHT lokal gespeichert
                            
                            if let user = Auth.auth().currentUser {
                                Task {
                                    do {
                                        let changeRequest = user.createProfileChangeRequest()
                                        changeRequest.displayName = targetName
                                        try await changeRequest.commitChanges()
                                        
                                        if !targetPassword.isEmpty {
                                            try await user.updatePassword(to: targetPassword)
                                        }
                                        
                                        try await AuthService.shared.syncUserProfile(uid: user.uid, displayName: targetName)
                                    } catch {
                                        #if DEBUG
                                        print("Failed to update profile in Firebase: \(error.localizedDescription)")
                                        #endif
                                    }
                                }
                            }
                            
                            withAnimation {
                                showingCredentialsForm = false
                            }
                        } label: {
                            Text("Speichern".localized)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue)
                                .cornerRadius(10)
                        }
                        .buttonStyle(.premiumScale)
                    }
                }
                .sketchedCard(padding: 16, accentColor: .blue)
            }
        }
    }
}
