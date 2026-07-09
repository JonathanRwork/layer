import SwiftUI
import AuthenticationServices
import CryptoKit
import FirebaseAuth
import GoogleSignIn

// MARK: - Password Strength Model

enum PasswordStrength: Int, Comparable {
    case empty = 0
    case weak = 1
    case fair = 2
    case strong = 3
    case veryStrong = 4
    
    static func < (lhs: PasswordStrength, rhs: PasswordStrength) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
    
    var label: String {
        switch self {
        case .empty: return ""
        case .weak: return "Schwach".localized
        case .fair: return "Mittel".localized
        case .strong: return "Stark".localized
        case .veryStrong: return "Sehr stark".localized
        }
    }
    
    var color: Color {
        switch self {
        case .empty: return .clear
        case .weak: return .red
        case .fair: return .orange
        case .strong: return .yellow
        case .veryStrong: return .green
        }
    }
    
    static func evaluate(_ password: String) -> PasswordStrength {
        guard !password.isEmpty else { return .empty }
        
        var score = 0
        
        // Länge
        if password.count >= 6 { score += 1 }
        if password.count >= 10 { score += 1 }
        if password.count >= 14 { score += 1 }
        
        // Großbuchstaben
        if password.range(of: "[A-Z]", options: .regularExpression) != nil { score += 1 }
        // Kleinbuchstaben
        if password.range(of: "[a-z]", options: .regularExpression) != nil { score += 1 }
        // Ziffern
        if password.range(of: "[0-9]", options: .regularExpression) != nil { score += 1 }
        // Sonderzeichen
        if password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil { score += 1 }
        
        switch score {
        case 0...2: return .weak
        case 3...4: return .fair
        case 5...6: return .strong
        default:    return .veryStrong
        }
    }
}

struct LoginView: View {
    @StateObject private var authService = AuthService.shared
    
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var isRegistering = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var isLoading = false
    @State private var emailTouched = false
    @State private var acceptPrivacyConsent = false
    
    var dismissOnSuccess: Bool = false
    @Environment(\.dismiss) var dismiss
    
    // For Apple Sign-In nonce
    @State private var currentNonce: String?
    
    // MARK: - Validation
    
    private var isEmailValid: Bool {
        let pattern = #"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }
    
    private var passwordStrength: PasswordStrength {
        PasswordStrength.evaluate(password)
    }
    
    private var isFormValid: Bool {
        let baseValid = isEmailValid && !password.isEmpty
        if isRegistering {
            return baseValid && !displayName.isEmpty && passwordStrength >= .fair && acceptPrivacyConsent
        }
        return baseValid
    }
    
    var body: some View {
        ZStack {
            // Dark sketched paper background
            Color.black.ignoresSafeArea()
            
            // Atmospheric overlay/glow
            VStack {
                Circle()
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 300, height: 300)
                    .blur(radius: 80)
                    .offset(x: -100, y: -100)
                Spacer()
                Circle()
                    .fill(Color.cyan.opacity(0.12))
                    .frame(width: 300, height: 300)
                    .blur(radius: 80)
                    .offset(x: 100, y: 100)
            }
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Logo Header
                    VStack(spacing: 12) {
                        ZStack {
                            SketchyCircle(wobble: 1.5, frequency: 5)
                                .stroke(Color.orange.sketchTinted().opacity(0.75), lineWidth: 2)
                                .frame(width: 90, height: 90)
                            
                            SketchedIcon(name: "hanger", color: .orange, size: 44)
                        }
                        .padding(.top, 40)
                        
                        Text("LAYER")
                            .font(.system(size: 32, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .tracking(6)
                        
                        Text("Dein smarter, bekleideter Wetter-Assistent".localized)
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                    
                    // Form Card
                    VStack(spacing: 16) {
                        Text(isRegistering ? "Neues Konto erstellen".localized : "Anmelden".localized)
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 8)
                        
                        if isRegistering {
                            // Name Input
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ANZEIGENAME".localized)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.5))
                                
                                ZStack {
                                    SketchyRectangle(wobble: 0.8, overshoot: 4)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                    
                                    TextField("", text: $displayName, prompt: Text("Z. B. Jonathan".localized).foregroundColor(.white.opacity(0.25)))
                                        .font(.system(size: 14, design: .monospaced))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .autocorrectionDisabled()
                                }
                                .frame(height: 44)
                            }
                        }
                        
                        // Email Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text("E-MAIL ADRESSE".localized)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.5))
                            
                            ZStack {
                                SketchyRectangle(wobble: 1.0, overshoot: 3)
                                    .stroke(
                                        emailTouched && !email.isEmpty
                                            ? (isEmailValid ? Color.green.opacity(0.6) : Color.red.opacity(0.6))
                                            : Color.white.opacity(0.2),
                                        lineWidth: 1
                                    )
                                
                                HStack {
                                    TextField("", text: $email, prompt: Text("name@example.com").foregroundColor(.white.opacity(0.25)))
                                        .font(.system(size: 14, design: .monospaced))
                                        .foregroundColor(.white)
                                        .keyboardType(.emailAddress)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .onChange(of: email) { oldValue, newValue in
                                            if !emailTouched { emailTouched = true }
                                        }
                                    
                                    if emailTouched && !email.isEmpty {
                                        Image(systemName: isEmailValid ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundColor(isEmailValid ? .green : .red.opacity(0.7))
                                            .font(.system(size: 16))
                                            .transition(.scale.combined(with: .opacity))
                                    }
                                }
                                .padding(.horizontal, 12)
                            }
                            .frame(height: 44)
                            .animation(.easeInOut(duration: 0.2), value: isEmailValid)
                            
                            if emailTouched && !email.isEmpty && !isEmailValid {
                                Text("Bitte gib eine gültige E-Mail Adresse ein.".localized)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.red.opacity(0.8))
                                    .transition(.opacity)
                            }
                        }
                        
                        // Password Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text("PASSWORT".localized)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.5))
                            
                            ZStack {
                                SketchyRectangle(wobble: 0.9, overshoot: 5)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                
                                SecureField("", text: $password, prompt: Text("••••••••").foregroundColor(.white.opacity(0.25)))
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .textInputAutocapitalization(.never)
                            }
                            .frame(height: 44)
                            
                            if !isRegistering {
                                HStack {
                                    Spacer()
                                    Button(action: handlePasswordReset) {
                                        Text("Passwort vergessen?".localized)
                                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                            .foregroundColor(.orange.opacity(0.85))
                                    }
                                }
                                .padding(.top, 1)
                            }
                            
                            // Password Strength Indicator (nur bei Registrierung)
                            if isRegistering && !password.isEmpty {
                                VStack(alignment: .leading, spacing: 4) {
                                    // Balken
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(Color.white.opacity(0.08))
                                                .frame(height: 4)
                                            
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(passwordStrength.color)
                                                .frame(
                                                    width: geo.size.width * CGFloat(passwordStrength.rawValue) / 4.0,
                                                    height: 4
                                                )
                                                .animation(.easeInOut(duration: 0.25), value: passwordStrength)
                                        }
                                    }
                                    .frame(height: 4)
                                    
                                    // Label
                                    Text(passwordStrength.label)
                                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                                        .foregroundColor(passwordStrength.color)
                                        .animation(.easeInOut(duration: 0.2), value: passwordStrength)
                                    
                                    if passwordStrength == .weak {
                                        Text("Min. 6 Zeichen, Groß-/Kleinbuchstaben, Ziffern".localized)
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.35))
                                    }
                                }
                                .padding(.top, 2)
                                .transition(.opacity)
                            }
                        }
                        
                        if isRegistering {
                            HStack(alignment: .top, spacing: 10) {
                                Button(action: { acceptPrivacyConsent.toggle() }) {
                                    Image(systemName: acceptPrivacyConsent ? "checkmark.square.fill" : "square")
                                        .foregroundColor(acceptPrivacyConsent ? .orange : .white.opacity(0.4))
                                        .font(.system(size: 16))
                                }
                                .buttonStyle(.plain)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 0) {
                                        Text("Ich stimme den ".localized)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.6))
                                        
                                        Link("AGB".localized, destination: URL(string: "https://www.jbrapp.de/layer/agb.html?v=2")!)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(.blue)
                                        
                                        Text(" und der ".localized)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.6))
                                    }
                                    
                                    HStack(spacing: 0) {
                                        Link("Datenschutzerklärung".localized, destination: URL(string: "https://www.jbrapp.de/layer/datenschutz.html?v=2")!)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(.blue)
                                        
                                        Text(" zu.".localized)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(.white.opacity(0.6))
                                    }
                                }
                            }
                            .padding(.top, 4)
                        }
                        
                        if let error = errorMessage {
                            Text(error)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)
                        }
                        
                        if let success = successMessage {
                            Text(success)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.green)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)
                        }
                        
                        // Submit Button
                        Button(action: handleAuthAction) {
                            ZStack {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text(isRegistering ? "Registrieren".localized : "Einloggen".localized)
                                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                                        .foregroundColor(.white)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                ZStack {
                                    Color.white.opacity(0.05)
                                    SketchyRectangle(wobble: 1.2, overshoot: 6)
                                        .stroke(Color.orange.sketchTinted().opacity(0.8), lineWidth: 1.5)
                                }
                            )
                        }
                        .disabled(isLoading || !isFormValid)
                        .opacity(isFormValid ? 1.0 : 0.5)
                        .padding(.top, 8)
                        
                        // Toggle Auth Mode
                        Button(action: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                isRegistering.toggle()
                                errorMessage = nil
                            }
                        }) {
                            Text(isRegistering ? "Bereits ein Konto? Hier anmelden".localized : "Noch kein Konto? Registrieren".localized)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.white.opacity(0.6))
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 4)
                        }
                    }
                    .padding(20)
                    .background(
                        ZStack {
                            Color(white: 0.06).opacity(0.85)
                            SketchyRectangle(wobble: 1.4, overshoot: 8)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
                        }
                    )
                    .padding(.horizontal, 16)
                    
                    // Separator
                    HStack(spacing: 12) {
                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 1)
                        Text("ODER".localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.3))
                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 1)
                    }
                    .padding(.horizontal, 24)
                    
                    // Social / Alternates Card
                    VStack(spacing: 12) {
                        // Apple Sign-In
                        SignInWithAppleButton(.signIn,
                            onRequest: configureAppleSignIn,
                            onCompletion: handleAppleSignInResult
                        )
                        .signInWithAppleButtonStyle(.white)
                        .frame(height: 46)
                        .cornerRadius(8)
                         
                         // Google Sign-In
                         Button(action: handleGoogleSignIn) {
                             HStack(spacing: 12) {
                                 ZStack {
                                     Circle()
                                         .fill(
                                             AngularGradient(
                                                 colors: [.init(red: 0.92, green: 0.26, blue: 0.21),
                                                          .init(red: 0.98, green: 0.74, blue: 0.02),
                                                          .init(red: 0.20, green: 0.66, blue: 0.33),
                                                          .init(red: 0.26, green: 0.52, blue: 0.96),
                                                          .init(red: 0.92, green: 0.26, blue: 0.21)],
                                                 center: .center
                                             )
                                         )
                                         .frame(width: 16, height: 16)
                                 }
                                 .frame(width: 24, height: 24)
                                 .background(Color.white.opacity(0.1))
                                 .clipShape(Circle())
                                 
                                 Text("Mit Google anmelden".localized)
                                     .font(.system(size: 13, weight: .bold, design: .monospaced))
                                     .foregroundColor(.white)
                             }
                             .frame(maxWidth: .infinity)
                             .frame(height: 46)
                             .background(
                                 ZStack {
                                     Color(white: 0.05)
                                     SketchyRectangle(wobble: 1.2, overshoot: 6)
                                         .stroke(Color.red.sketchTinted().opacity(0.5), lineWidth: 1.5)
                                 }
                             )
                         }
                         .disabled(isLoading)
                        
                        // Guest mode
                        Button(action: handleGuestSignIn) {
                            Text("Als Gast fortfahren".localized)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    ZStack {
                                        Color(white: 0.05)
                                        SketchyRectangle(wobble: 1.1, overshoot: 5)
                                            .stroke(Color.cyan.sketchTinted().opacity(0.6), lineWidth: 1)
                                    }
                                )
                        }
                        .disabled(isLoading)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Actions Logic
    
    private func handleAuthAction() {
        guard !email.isEmpty && !password.isEmpty else {
            errorMessage = "Bitte fülle alle Felder aus.".localized
            return
        }
        
        guard isEmailValid else {
            errorMessage = "Bitte gib eine gültige E-Mail Adresse ein.".localized
            return
        }
        
        if isRegistering && displayName.isEmpty {
            errorMessage = "Bitte gib einen Anzeigenamen an.".localized
            return
        }
        
        if isRegistering && passwordStrength < .fair {
            errorMessage = "Dein Passwort ist zu schwach. Verwende mindestens 6 Zeichen mit Groß-/Kleinbuchstaben und Ziffern.".localized
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                if isRegistering {
                    try await authService.register(email: email, password: password, displayName: displayName)
                    isLoading = false
                    if dismissOnSuccess {
                        dismiss()
                    }
                } else {
                    try await authService.login(email: email, password: password)
                    isLoading = false
                    if dismissOnSuccess {
                        dismiss()
                    }
                }
            } catch {
                isLoading = false
                errorMessage = mapAuthError(error)
            }
        }
    }
    
    private func handleGuestSignIn() {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                try await authService.signInAnonymously()
                isLoading = false
                if dismissOnSuccess {
                    dismiss()
                }
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func handlePasswordReset() {
        guard !email.isEmpty else {
            errorMessage = "Bitte gib zuerst deine E-Mail-Adresse ein.".localized
            return
        }
        guard isEmailValid else {
            errorMessage = "Bitte gib eine gültige E-Mail-Adresse ein.".localized
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                try await Auth.auth().sendPasswordReset(withEmail: email)
                isLoading = false
                successMessage = "Falls dieses Konto existiert, wurde eine E-Mail gesendet.".localized
            } catch {
                // Generische Nachricht anzeigen, um Account-Enumeration zu verhindern
                isLoading = false
                successMessage = "Falls dieses Konto existiert, wurde eine E-Mail gesendet.".localized
            }
        }
    }
    
    private func mapAuthError(_ error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain.contains("Auth") else {
            return error.localizedDescription
        }
        
        if let errorCode = AuthErrorCode(rawValue: nsError.code) {
            switch errorCode {
            case .wrongPassword, .userNotFound, .invalidEmail, .userDisabled:
                return "E-Mail oder Passwort ist ungültig.".localized
            case .networkError:
                return "Netzwerkfehler. Bitte überprüfe deine Internetverbindung.".localized
            case .tooManyRequests:
                return "Zu viele Fehlversuche. Bitte warte einen Moment.".localized
            default:
                break
            }
        }
        return error.localizedDescription
    }
    
    // MARK: - Sign in with Apple Configuration
    
    private func configureAppleSignIn(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = randomNonceString()
        currentNonce = nonce
        request.nonce = sha256(nonce)
        request.requestedScopes = [.fullName, .email]
    }
    
    private func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
                guard let nonce = currentNonce else {
                    errorMessage = "Ungültige Nonce für Apple Sign-in."
                    return
                }
                guard let appleIDToken = appleIDCredential.identityToken else {
                    errorMessage = "Konnte Identity Token von Apple nicht abrufen."
                    return
                }
                guard let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                    errorMessage = "Konnte ID Token nicht in String konvertieren."
                    return
                }
                
                let credential = OAuthProvider.credential(providerID: .apple, idToken: idTokenString, rawNonce: nonce)
                
                isLoading = true
                Task {
                    do {
                        let authResult = try await Auth.auth().signIn(with: credential)
                        let user = authResult.user
                        
                        // Sync profile
                        let name = [appleIDCredential.fullName?.givenName, appleIDCredential.fullName?.familyName]
                            .compactMap { $0 }
                            .joined(separator: " ")
                        
                        let finalName = name.isEmpty ? (user.displayName ?? "User") : name
                        
                        try await authService.syncUserProfile(uid: user.uid, displayName: finalName)
                        
                        isLoading = false
                        if dismissOnSuccess {
                            dismiss()
                        }
                    } catch {
                        isLoading = false
                        errorMessage = error.localizedDescription
                    }
                }
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Helper Methods for Apple Sign-In
    
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        var randomBytes = [UInt8](repeating: 0, count: length)
        let err = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
        if err != errSecSuccess {
            fatalError("Unable to generate random bytes: \(err)")
        }
        
        let charset: [Character] =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvxyz")
        
        let nonce = randomBytes.map { byte in
            charset[Int(byte) % charset.count]
        }
        
        return String(nonce)
    }
    
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()
        return hashString
    }
    
    // MARK: - Google Sign-In Action
    
    private func handleGoogleSignIn() {
        guard let rootVC = UIViewController.topMostViewController() else {
            errorMessage = "Konnte ViewController für Google Sign-In nicht finden."
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                try await authService.signInWithGoogle(presenting: rootVC)
                isLoading = false
                if dismissOnSuccess {
                    dismiss()
                }
            } catch {
                isLoading = false
                // Ignoriere Abbruch durch den Nutzer (Fehlercode -5)
                let nsError = error as NSError
                if nsError.domain == "com.google.GIDSignIn" && nsError.code == -5 {
                    return
                }
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - View Controller Helpers for Google Sign-In

extension UIApplication {
    var keyWindow: UIWindow? {
        self.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}

extension UIViewController {
    static func topMostViewController() -> UIViewController? {
        guard let root = UIApplication.shared.keyWindow?.rootViewController else {
            return nil
        }
        return topMost(of: root)
    }
    
    private static func topMost(of viewController: UIViewController) -> UIViewController {
        if let presented = viewController.presentedViewController {
            return topMost(of: presented)
        }
        if let navigationController = viewController as? UINavigationController,
           let visible = navigationController.visibleViewController {
            return topMost(of: visible)
        }
        if let tabBarController = viewController as? UITabBarController,
           let selected = tabBarController.selectedViewController {
            return topMost(of: selected)
        }
        return viewController
    }
}
