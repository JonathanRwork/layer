import SwiftUI
import PhotosUI
import CoreLocation
import FirebaseAuth

struct OnboardingView: View {
    var geminiService: GeminiServiceProtocol = GeminiService()
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    @ObservedObject var weatherViewModel: WeatherViewModel
    
    // Persist onboarding step across app restarts & verification transitions
    @AppStorage("onboardingStep") private var currentStep = 0
    private let totalSteps = 12
    
    // Auth and onboarding completion
    @StateObject private var authService = AuthService.shared
    @State private var isCompleting = false
    @State private var completeError: String?
    
    // Slide 2: Style Preference
    @AppStorage("outfitStylePreference") private var outfitStylePreference: String = "Regular"
    
    // Slides 4 & 5: Sensitivities
    @AppStorage("bodyTemp_headNeckShoulders") private var headSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_armsUnderarms") private var armsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_chestBackBelly") private var torsoSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_buttIntimate") private var pelvisSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_thighCalf") private var legsSensitivity: TemperatureSensitivity = .neutral
    @AppStorage("bodyTemp_footSoleHeel") private var feetSensitivity: TemperatureSensitivity = .neutral
    
    // Active zone for interactive body model
    @State private var selectedAreaUpper: UpperArea? = .head
    @State private var selectedAreaLower: LowerArea? = .legs
    
    enum UpperArea: String, CaseIterable {
        case head = "Kopf, Hals, Schultern"
        case arms = "Arme, Achseln"
        case torso = "Brust, Rücken, Bauch"
    }
    
    enum LowerArea: String, CaseIterable {
        case pelvis = "Intimbereich & Gesäß"
        case legs = "Oberschenkel & Waden"
        case feet = "Füße & Fersen"
    }
    
    // Photo selection state
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var inputImage: UIImage? = nil
    @State private var isProcessingAndAnalyzing = false
    @State private var isShowingCamera = false
    @State private var isShowingCameraAlert = false
    
    // AI details state
    @State private var apiError: String? = nil
    @State private var streamingText = ""
    @State private var hasAddedFirstItem = false
    
    // Details review fields
    @State private var clothingName = ""
    @State private var selectedCategory: ClothingCategory = .top
    @State private var selectedWeather: WeatherSuitability = .mild
    @State private var detectedColor = ""
    @State private var detectedBrand = ""
    @State private var detectedLength = ""
    @State private var detectedType = ""
    @State private var detectedPattern = ""
    @State private var tags: [String] = []
    @State private var newTagText = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, newTag, color, brand, pattern, length
    }
    
    // Animations
    @State private var pulseScale: CGFloat = 1.0
    @State private var bubbleAnimation = false
    
    init(wardrobeViewModel: WardrobeViewModel, weatherViewModel: WeatherViewModel) {
        self.wardrobeViewModel = wardrobeViewModel
        self.weatherViewModel = weatherViewModel
    }
    
    var body: some View {
        ZStack {
            // Dark sketched paper background
            Color.black.ignoresSafeArea()
            
            // Atmospheric animated overlay
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 320, height: 320)
                    .blur(radius: 80)
                    .scaleEffect(pulseScale)
                    .offset(x: -80, y: -100)
                
                Circle()
                    .fill(Color.cyan.opacity(0.08))
                    .frame(width: 320, height: 320)
                    .blur(radius: 80)
                    .scaleEffect(pulseScale * 0.95)
                    .offset(x: 80, y: 150)
            }
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                    pulseScale = 1.12
                }
            }
            
            GridOverlayView()
                .opacity(0.02)
                .ignoresSafeArea()
            
            // Main content stack
            VStack(spacing: 0) {
                // Top Progress indicator
                headerProgressView
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                
                // Active slide area
                ZStack {
                    switch currentStep {
                    case 0:
                        slideWelcome
                    case 1:
                        slideHowItWorks
                    case 2:
                        slideStylePreference
                    case 3:
                        slideSensitivityIntro
                    case 4:
                        slideUpperBodySensitivity
                    case 5:
                        slideLowerBodySensitivity
                    case 6:
                        slideLocationPermission
                    case 7:
                        slideClothingIntro
                    case 8:
                        slideAddPhoto
                    case 9:
                        slideReviewItem
                    case 10:
                        slideAuthAccount
                    case 11:
                        slideOnboardingComplete
                    default:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
                .id(currentStep)
                
                // Footer Navigation
                footerNavigationView
                    .padding(.bottom, 16)
            }
            .padding(.horizontal)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $isShowingCamera) {
            CameraImagePicker(onImagePicked: { img in
                processCapturedImage(img)
            })
        }
        .alert("Kamera nicht verfügbar".localized, isPresented: $isShowingCameraAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Die Kamera kann auf diesem Gerät (oder Simulator) nicht geöffnet werden.".localized)
        }
        // Auto-advance once the user successfully registers/logs in
        .onChange(of: authService.currentUser?.uid) { _, newUid in
            if newUid != nil && currentStep == 10 {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    currentStep = 11
                }
            } else if newUid == nil {
                // Reset onboarding steps if the user logs out or deletes their account
                currentStep = 0
            }
        }
    }
    
    // MARK: - Navigation Actions
    
    private func nextStep() {
        if currentStep < totalSteps - 1 {
            HapticHelper.triggerMedium()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                currentStep += 1
            }
        }
    }
    
    private func prevStep() {
        if currentStep > 0 {
            HapticHelper.triggerLight()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                currentStep -= 1
            }
        }
    }
    
    // MARK: - Header Progress Indicator
    
    private var headerProgressView: some View {
        VStack(spacing: 6) {
            HStack {
                Text("ONBOARDING".localized)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                Spacer()
                Text("Schritt ".localized + "\(currentStep + 1)" + " von ".localized + "\(totalSteps)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.horizontal, 24)
            
            GeometryReader { barGeo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.orange)
                        .frame(width: barGeo.size.width * CGFloat(currentStep) / CGFloat(totalSteps - 1), height: 6)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: currentStep)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 24)
        }
    }
    
    // MARK: - Slide Views
    
    // Slide 0: Welcome Mascot
    private var slideWelcome: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Text("LAYER")
                .font(.system(size: 38, weight: .black, design: .monospaced))
                .foregroundColor(.orange)
                .tracking(8)
                .shadow(color: .orange.opacity(0.3), radius: 10, x: 0, y: 4)
            
            MascotDialogueView(
                text: "Ach hallo! 🤖\n\nKennst du nicht das Problem auch, dass du nicht weißt, was du anziehen willst bei dem Wetter?",
                bubbleColor: .orange
            )
            
            // Direct jump to Auth for existing users
            Button {
                HapticHelper.triggerLight()
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    currentStep = 10
                }
            } label: {
                Text("Ich habe bereits ein Konto. Jetzt anmelden.".localized)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.orange)
                    .underline()
            }
            
            Spacer()
        }
        .onAppear {
            if authService.currentUser == nil {
                Task {
                    do {
                        try await authService.signInAnonymously()
                    } catch {
                        #if DEBUG
                        print("Silent anonymous sign-in failed: \(error)")
                        #endif
                    }
                }
            }
        }
    }
    
    // Slide 1: How it works
    private var slideHowItWorks: some View {
        VStack(spacing: 20) {
            Text("WIE FUNKTIONIERT LAYER?")
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            Text("In 3 einfachen Schritten zum perfekten Style:")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            VStack(spacing: 16) {
                howItWorksRow(number: "1", title: "Kleiderschrank digitalisieren", desc: "Mache Fotos von deinen Klamotten. Unsere KI schneidet sie automatisch aus und kategorisiert sie.", color: .blue)
                howItWorksRow(number: "2", title: "Wetter & Temperatur abgleichen", desc: "Wir prüfen das lokale Wetter und passen die Kleidung an dein persönliches Temperaturempfinden an.", color: .cyan)
                howItWorksRow(number: "3", title: "Perfektes Outfit anziehen", desc: "Du erhältst täglich maßgeschneiderte Outfitvorschläge, die stylisch aussehen und perfekt zum Wetter passen.", color: .green)
            }
            .padding(.top, 10)
            
            Spacer()
        }
    }
    
    // Slide 2: Style preference
    private var slideStylePreference: some View {
        VStack(spacing: 16) {
            Text("DEIN OUTFIT-STIL".localized)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            Text("Wähle deine bevorzugte Passform. Das verändert den Look deines Avatars live!".localized)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            SecretMascotView(isStatic: true)
                .frame(width: 140, height: 140)
                .padding(.vertical, 8)
                .scaleEffect(bubbleAnimation ? 1.05 : 1.0)
                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: bubbleAnimation)
                .onAppear { bubbleAnimation = true }
            
            VStack(spacing: 8) {
                ForEach(["Slim-Fit", "Regular", "Baggy", "Oversized"], id: \.self) { style in
                    Button {
                        HapticHelper.triggerLight()
                        outfitStylePreference = style
                    } label: {
                        HStack {
                            Text(style.localized)
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                            Spacer()
                            if outfitStylePreference == style {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.cyan)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(outfitStylePreference == style ? Color.cyan.opacity(0.15) : Color.white.opacity(0.04))
                                SketchyRectangle(wobble: 1.0, overshoot: 2)
                                    .stroke(outfitStylePreference == style ? Color.cyan : Color.white.opacity(0.12), lineWidth: 1.2)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            
            Spacer()
        }
    }
    
    // Slide 3: Temperature sensitivity introduction
    private var slideSensitivityIntro: some View {
        VStack(spacing: 24) {
            Spacer()
            
            MascotDialogueView(
                text: "Wusstest du, dass dein Kälte- und Wärmeempfinden eine riesige Rolle spielt?\n\nManche Leute frieren am Hals, während andere bei gleichem Wetter kurze Hosen tragen. ❄️🔥",
                bubbleColor: .pink
            )
            
            Text("Lass uns dein individuelles Temperaturempfinden für verschiedene Körperbereiche einstellen, damit Layer die perfekten Lagen (Layer) vorschlagen kann.".localized)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .lineSpacing(4)
            
            Spacer()
        }
    }
    
    // Slide 4: Upper Body Sensitivity Settings
    private var slideUpperBodySensitivity: some View {
        VStack(spacing: 16) {
            Text("OBERKÖRPER".localized)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            HStack(spacing: 12) {
                // Interactive upper body sketch
                upperBodySketch
                    .frame(width: 130, height: 220)
                
                // Selection panel
                VStack(alignment: .leading, spacing: 10) {
                    if let area = selectedAreaUpper {
                        Text(area.rawValue.localized)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        
                        let binding = upperSensitivityBinding(for: area)
                        
                        VStack(spacing: 8) {
                            ForEach(TemperatureSensitivity.allCases, id: \.self) { val in
                                Button {
                                    HapticHelper.triggerMedium()
                                    binding.wrappedValue = val
                                } label: {
                                    HStack {
                                        Text(val.emoji)
                                        Text(val.displayName)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        Spacer()
                                        if binding.wrappedValue == val {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(val.color)
                                                .font(.system(size: 12))
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(binding.wrappedValue == val ? val.color.opacity(0.12) : Color.white.opacity(0.04))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .stroke(binding.wrappedValue == val ? val.color.opacity(0.4) : Color.clear, lineWidth: 1)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        
                        Text(upperDescription(for: area))
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(white: 0.05).opacity(0.8))
                        SketchyRectangle(wobble: 1.2, overshoot: 3)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1.2)
                    }
                )
            }
            .padding(.horizontal, 4)
            
            HStack(spacing: 6) {
                ForEach(UpperArea.allCases, id: \.self) { area in
                    Button {
                        HapticHelper.triggerLight()
                        selectedAreaUpper = area
                    } label: {
                        Text((area.rawValue.components(separatedBy: ",").first ?? "").localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(selectedAreaUpper == area ? .orange : .white.opacity(0.6))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedAreaUpper == area ? Color.orange.opacity(0.15) : Color.white.opacity(0.03))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(selectedAreaUpper == area ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.premiumScale)
                }
            }
            .padding(.top, 4)
            
            Spacer()
        }
    }
    
    // Slide 5: Lower Body Sensitivity Settings
    private var slideLowerBodySensitivity: some View {
        VStack(spacing: 16) {
            Text("UNTERKÖRPER".localized)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            HStack(spacing: 12) {
                // Interactive lower body sketch
                lowerBodySketch
                    .frame(width: 130, height: 220)
                
                // Selection panel
                VStack(alignment: .leading, spacing: 10) {
                    if let area = selectedAreaLower {
                        Text(area.rawValue.localized)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        
                        let binding = lowerSensitivityBinding(for: area)
                        
                        VStack(spacing: 8) {
                            ForEach(TemperatureSensitivity.allCases, id: \.self) { val in
                                Button {
                                    HapticHelper.triggerMedium()
                                    binding.wrappedValue = val
                                } label: {
                                    HStack {
                                        Text(val.emoji)
                                        Text(val.displayName)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        Spacer()
                                        if binding.wrappedValue == val {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(val.color)
                                                .font(.system(size: 12))
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(binding.wrappedValue == val ? val.color.opacity(0.12) : Color.white.opacity(0.04))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .stroke(binding.wrappedValue == val ? val.color.opacity(0.4) : Color.clear, lineWidth: 1)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        
                        Text(lowerDescription(for: area))
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(white: 0.05).opacity(0.8))
                        SketchyRectangle(wobble: 1.2, overshoot: 3)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1.2)
                    }
                )
            }
            .padding(.horizontal, 4)
            
            HStack(spacing: 6) {
                ForEach(LowerArea.allCases, id: \.self) { area in
                    Button {
                        HapticHelper.triggerLight()
                        selectedAreaLower = area
                    } label: {
                        Text((area.rawValue.components(separatedBy: " & ").first ?? "").localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(selectedAreaLower == area ? .orange : .white.opacity(0.6))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedAreaLower == area ? Color.orange.opacity(0.15) : Color.white.opacity(0.03))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(selectedAreaLower == area ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.premiumScale)
                }
            }
            .padding(.top, 4)
            
            Spacer()
        }
    }
    
    // Slide 6: Location Permission
    private var slideLocationPermission: some View {
        VStack(spacing: 20) {
            Text("STANDORT & WETTER".localized)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            Text("Für passgenaue Empfehlungen an deinem aktuellen Standort.".localized)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
            
            VStack(spacing: 16) {
                if weatherViewModel.locationAuthStatus == .authorizedWhenInUse || weatherViewModel.locationAuthStatus == .authorizedAlways {
                    ZStack {
                        SketchyCircle(wobble: 1.2, frequency: 3)
                            .stroke(Color.green, lineWidth: 2)
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "checkmark")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.green)
                    }
                    
                    Text("Standort erfolgreich freigegeben! 🎉".localized)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                        .multilineTextAlignment(.center)
                    
                    Text("Layer kann dir nun automatisch das Wetter an deinem Ort anzeigen und passende Outfits empfehlen.".localized)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ZStack {
                        SketchyCircle(wobble: 1.3, frequency: 4)
                            .stroke(Color.cyan.opacity(0.6), lineWidth: 1.5)
                            .frame(width: 80, height: 80)
                        
                        SketchedIcon(name: "location", color: .cyan, size: 36)
                    }
                    
                    Text("Layer benötigt deinen Standort, um das Wetter abzurufen.".localized)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Button {
                        HapticHelper.triggerMedium()
                        weatherViewModel.requestLocationPermission()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Standortzugriff erlauben".localized)
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                            Spacer()
                        }
                        .padding(.vertical, 12)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.cyan.opacity(0.12))
                                SketchyRectangle(wobble: 1.0, overshoot: 3)
                                    .stroke(Color.cyan, lineWidth: 1.2)
                            }
                        )
                    }
                    .buttonStyle(.premiumScale)
                    .padding(.horizontal, 24)
                    
                    if weatherViewModel.locationAuthStatus == .denied || weatherViewModel.locationAuthStatus == .restricted {
                        Text("Standortzugriff wurde verweigert. Du kannst ihn in den iOS-Einstellungen aktivieren. Du kannst aber auch trotzdem fortfahren.".localized)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                }
            }
            .padding(20)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.02))
                    SketchyRectangle(wobble: 1.1, overshoot: 4)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
                }
            )
            
            Spacer()
        }
    }
    
    // Slide 7: Sign Up / Sign In (Konto erstellen oder Anmelden)
    private var slideAuthAccount: some View {
        VStack(spacing: 0) {
            if let user = authService.currentUser, !user.isAnonymous {
                VStack(spacing: 20) {
                    Text("ANGEMELDET".localized)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .tracking(2)
                    
                    Text("Du bist bereits angemeldet als:".localized)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Text(user.displayName ?? user.email ?? "Angemeldeter Nutzer".localized)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.orange)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(8)
                    
                    Button(action: {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                            currentStep = 11
                        }
                    }) {
                        Text("Weiter".localized)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.orange)
                                    SketchyRectangle(wobble: 1.1, overshoot: 3)
                                        .stroke(Color.orange, lineWidth: 1.5)
                                }
                            )
                    }
                    .buttonStyle(.premiumScale)
                    
                    Button(action: {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        do {
                            try authService.logout()
                        } catch {
                            #if DEBUG
                            print("Logout failed: \(error.localizedDescription)")
                            #endif
                        }
                    }) {
                        Text("Abmelden / Anderes Konto".localized)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.red.opacity(0.8))
                            .padding(.top, 8)
                    }
                }
                .padding(24)
                .background(
                    ZStack {
                        Color(white: 0.06).opacity(0.85)
                        SketchyRectangle(wobble: 1.2, overshoot: 6)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
                    }
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 0) {
                    Text("REGISTRIERUNG / ANMELDUNG".localized)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .tracking(2)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                    
                    Text("Erstelle ein Konto, um deinen Kleiderschrank sicher in der Cloud zu speichern.".localized)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    
                    // Embed the original LoginView directly. When it succeeds, it writes authService.currentUser
                    // which triggers the .onChange to auto-advance to step 8.
                    LoginView()
                        .cornerRadius(18)
                        .overlay(
                            SketchyRectangle(wobble: 1.2, overshoot: 4)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
                        )
                        .padding(.horizontal, 4)
                        .padding(.bottom, 12)
                }
            }
        }
    }
    
    // Slide 8: Wardrobe Add Intro
    private var slideClothingIntro: some View {
        VStack(spacing: 24) {
            Spacer()
            
            MascotDialogueView(
                text: "Lass uns deinen Kleiderschrank füllen! 👕🧥👟\n\nUm loszulegen, fügen wir jetzt dein allererstes Kleidungsstück hinzu.",
                bubbleColor: .green
            )
            
            Text("Das kann ein T-Shirt, eine Hose, deine Lieblingsschuhe oder eine Jacke sein. Unsere künstliche Intelligenz entfernt automatisch den Hintergrund und liest alle Details wie Farbe, Muster und Wettertauglichkeit aus!")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .lineSpacing(4)
            
            Spacer()
        }
    }
    
    // Slide 9: Add Photo (Choose picture)
    private var slideAddPhoto: some View {
        VStack(spacing: 16) {
            Text("FOTO HINZUFÜGEN".localized)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .tracking(2)
            
            Text("Wähle ein Kleidungsstück aus deiner Galerie oder nimm ein neues Foto auf.".localized)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
            
            if isProcessingAndAnalyzing {
                VStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 140, height: 140)
                        .shimmering()
                        .overlay(
                            SketchyRectangle(wobble: 1.5, overshoot: 4)
                                .stroke(Color.blue.opacity(0.4), lineWidth: 1.5)
                        )
                    
                    Text("KI analysiert Kleidungsstück...".localized)
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                        .shimmering()
                    
                    if !streamingText.isEmpty {
                        ScrollView {
                            Text(streamingText)
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(.green.opacity(0.9))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                                .background(Color.black.opacity(0.6))
                                .cornerRadius(8)
                        }
                        .frame(height: 70)
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            } else {
                if let image = inputImage {
                    VStack(spacing: 14) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                            .cornerRadius(12)
                            .overlay(
                                SketchyRectangle(wobble: 1.2, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.7), lineWidth: 1.5)
                            )
                        
                        Text("Bild erfolgreich geladen und verarbeitet! Klicke auf 'Weiter' für die Detailprüfung.".localized)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.green)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button {
                            HapticHelper.triggerLight()
                            self.inputImage = nil
                        } label: {
                            Text("Anderes Bild wählen".localized)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.orange)
                        }
                    }
                } else {
                    VStack(spacing: 16) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack {
                                SketchedIcon(name: "photo", color: .blue, size: 24)
                                Text("Aus Galerie wählen".localized)
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                            }
                            .foregroundColor(.blue)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(12)
                            .overlay(
                                SketchyRectangle(wobble: 1.1, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.35), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            HapticHelper.triggerLight()
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                isShowingCamera = true
                            } else {
                                isShowingCameraAlert = true
                            }
                        } label: {
                            HStack {
                                SketchedIcon(name: "camera", color: .blue, size: 24)
                                Text("Foto mit Kamera machen".localized)
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                            }
                            .foregroundColor(.blue)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(12)
                            .overlay(
                                SketchyRectangle(wobble: 1.1, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.35), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.premiumScale)
                    }
                    .padding(.horizontal, 24)
                }
            }
            
            if let error = apiError {
                Text(error)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Spacer()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem = newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    processCapturedImage(image)
                } else {
                    await MainActor.run {
                        apiError = "Bild konnte nicht geladen werden.".localized
                    }
                }
            }
        }
    }
    
    // Slide 10: Review Details & Save
    private var slideReviewItem: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                Text("DETAILS ÜBERPRÜFEN".localized)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .tracking(2)
                
                if let image = inputImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 120)
                        .cornerRadius(10)
                        .overlay(
                            SketchyRectangle(wobble: 1.0, overshoot: 3)
                                .stroke(Color.green.opacity(0.5), lineWidth: 1.2)
                        )
                }
                
                VStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Name des Kleidungsstücks".localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                        
                        TextField("Name".localized, text: $clothingName)
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                    )
                            )
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Kategorie".localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                        
                        HStack(spacing: 4) {
                            ForEach(ClothingCategory.allCases.filter { $0 != .all }, id: \.self) { cat in
                                Button {
                                    HapticHelper.triggerLight()
                                    selectedCategory = cat
                                } label: {
                                    Text(cat.displayName)
                                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                                        .foregroundColor(selectedCategory == cat ? .black : .white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            ZStack {
                                                if selectedCategory == cat {
                                                    RoundedRectangle(cornerRadius: 8).fill(Color.white)
                                                } else {
                                                    RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.04))
                                                }
                                            }
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Wetter-Eignung".localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                        
                        HStack(spacing: 4) {
                            ForEach(WeatherSuitability.allCases, id: \.self) { ws in
                                Button {
                                    HapticHelper.triggerLight()
                                    selectedWeather = ws
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(ws.emoji)
                                            .font(.system(size: 12))
                                        Text(ws.displayName.components(separatedBy: " ").first ?? "")
                                            .font(.system(size: 7, weight: .bold, design: .monospaced))
                                    }
                                    .foregroundColor(selectedWeather == ws ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(
                                        ZStack {
                                            if selectedWeather == ws {
                                                RoundedRectangle(cornerRadius: 8).fill(ws.color)
                                            } else {
                                                RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.04))
                                            }
                                        }
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Erkannte Attribute".localized)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                        
                        Group {
                            reviewAttributeRow(label: "Farbe".localized, text: $detectedColor)
                            reviewAttributeRow(label: "Marke".localized, text: $detectedBrand)
                            reviewAttributeRow(label: "Muster".localized, text: $detectedPattern)
                        }
                    }
                }
                .padding(14)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.02))
                        SketchyRectangle(wobble: 1.0, overshoot: 3)
                            .stroke(Color.green.opacity(0.35), lineWidth: 1.2)
                    }
                )
                
                Button {
                    saveClothingItem()
                } label: {
                    HStack {
                        Spacer()
                        Text("In den Kleiderschrank hängen".localized)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                        Spacer()
                    }
                    .padding(.vertical, 12)
                    .foregroundColor(.black)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(clothingName.isEmpty ? Color.gray : Color.green)
                            SketchyRectangle(wobble: 1.0, overshoot: 3)
                                .stroke(clothingName.isEmpty ? Color.gray : Color.green, lineWidth: 1.2)
                        }
                    )
                }
                .disabled(clothingName.isEmpty)
                .buttonStyle(.premiumScale)
                .padding(.horizontal, 8)
                .padding(.top, 8)
            }
            .padding(.bottom, 20)
        }
    }
    
    // Slide 11: Onboarding Completed
    private var slideOnboardingComplete: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Text("ALLES BEREIT! 🎉".localized)
                .font(.system(size: 24, weight: .black, design: .monospaced))
                .foregroundColor(.green)
                .tracking(4)
            
            MascotDialogueView(
                text: "Wow! Du hast alles erfolgreich eingerichtet! 🥳\n\nDein Kleiderschrank hat sein erstes Stück und ich kenne nun deine Stil- und Temperaturempfindungen.",
                bubbleColor: .green
            )
            
            Text("Klicke unten, um dein erstes Outfit basierend auf dem aktuellen Wetter an deinem Ort zu generieren.")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .lineSpacing(4)
            
            if let error = completeError {
                Text(error)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Footer Navigation View
    
    private var footerNavigationView: some View {
        HStack {
            // Back Button (hidden on Step 10 LoginView to prevent visual clutter, enabled elsewhere)
            if currentStep > 0 && currentStep != 10 && currentStep != 11 && !isProcessingAndAnalyzing {
                Button {
                    prevStep()
                } label: {
                    HStack(spacing: 6) {
                        SketchedIcon(name: "chevron.left", color: .white, size: 14)
                        Text("Zurück".localized)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(10)
                    .overlay(
                        SketchyRectangle(wobble: 0.8, overshoot: 2)
                            .stroke(Color.white.opacity(0.18), lineWidth: 1.0)
                    )
                }
                .buttonStyle(.premiumScale)
            }
            
            Spacer()
            
            // Next Button
            if currentStep == totalSteps - 1 {
                // Last slide: complete onboarding button
                Button {
                    Task {
                        await finishOnboarding()
                    }
                } label: {
                    HStack {
                        if isCompleting {
                            ProgressView()
                                .tint(.black)
                                .padding(.trailing, 8)
                        }
                        Text("App starten".localized)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.green)
                            SketchyRectangle(wobble: 1.2, overshoot: 3)
                                .stroke(Color.green, lineWidth: 1.5)
                        }
                    )
                }
                .buttonStyle(.premiumScale)
                .disabled(isCompleting)
            } else if currentStep == 10 {
                // Auth step has its own forms & signup options; hide default Next button
                EmptyView()
            } else if currentStep == 8 {
                // Slide 8: Choose photo (Next is disabled unless they picked an image)
                Button {
                    if inputImage != nil {
                        nextStep()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("Weiter")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                        SketchedIcon(name: "chevron.right", color: inputImage == nil ? .gray : .black, size: 14)
                    }
                    .foregroundColor(inputImage == nil ? .gray : .black)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(inputImage == nil ? Color.white.opacity(0.04) : Color.white)
                            if inputImage != nil {
                                SketchyRectangle(wobble: 1.0, overshoot: 2)
                                    .stroke(Color.white, lineWidth: 1.2)
                            }
                        }
                    )
                }
                .buttonStyle(.premiumScale)
                .disabled(inputImage == nil)
            } else if currentStep == 9 {
                // Slide 9 has its own large save button inside the card; hide footer Next
                EmptyView()
            } else {
                // Ordinary Next button
                Button {
                    nextStep()
                } label: {
                    HStack(spacing: 6) {
                        Text("Weiter")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                        SketchedIcon(name: "chevron.right", color: .black, size: 14)
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white)
                            SketchyRectangle(wobble: 1.0, overshoot: 2)
                                .stroke(Color.white, lineWidth: 1.2)
                        }
                    )
                }
                .buttonStyle(.premiumScale)
            }
        }
        .padding(.horizontal, 8)
    }
    
    // MARK: - Photo processing
    
    private func processCapturedImage(_ originalImage: UIImage) {
        isProcessingAndAnalyzing = true
        apiError = nil
        streamingText = ""
        
        let resizedImage = originalImage.resized(toMaxDimension: 512)
        
        Task {
            // 1. Run local Apple Vision analysis first
            let localResult = await LocalVisionService.shared.analyzeImageLocally(resizedImage)
            
            await MainActor.run {
                self.clothingName = "\(localResult.color) \(localResult.type)"
                self.detectedType = localResult.type
                self.detectedColor = localResult.color
                self.detectedBrand = localResult.brand
                self.detectedLength = localResult.length
                self.detectedPattern = localResult.pattern
                
                var newTags: [String] = []
                if !localResult.color.isEmpty { newTags.append(localResult.color) }
                if !localResult.type.isEmpty { newTags.append(localResult.type) }
                if !localResult.pattern.isEmpty && localResult.pattern != "Einfarbig" && localResult.pattern != "Solid" { newTags.append(localResult.pattern) }
                if !localResult.brand.isEmpty && localResult.brand != "Unbekannt" && localResult.brand != "Unknown" { newTags.append(localResult.brand) }
                if !localResult.length.isEmpty && localResult.length != "N/A" { newTags.append(localResult.length) }
                
                for tag in localResult.tags {
                    if !newTags.contains(tag) && !tag.isEmpty {
                        newTags.append(tag)
                    }
                }
                self.tags = newTags
                
                if let categoryEnum = ClothingCategory(rawValue: localResult.category) {
                    self.selectedCategory = categoryEnum
                }
                
                if let weatherEnum = WeatherSuitability(rawValue: localResult.weatherSuitability) {
                    self.selectedWeather = weatherEnum
                }
                
                self.streamingText = LanguageManager.shared.selectedLanguage == .english 
                    ? "Local Analysis Complete. Refining with AI..." 
                    : "Lokale Analyse fertig. Verfeinere mit KI..."
            }
            
            // 2. Start background removal concurrently
            async let bgRemovalTask = ImageBackgroundRemover.removeBackground(from: resizedImage)
            
            // 3. Start AI analysis concurrently
            async let aiAnalysisTask = geminiService.analyzeClothingStreaming(
                image: resizedImage,
                onUpdate: { partialText in
                    DispatchQueue.main.async {
                        self.streamingText = partialText
                    }
                }
            )
            
            // Fetch background removal first
            let transparentImage = await bgRemovalTask
            await MainActor.run {
                self.inputImage = transparentImage ?? resizedImage
            }
            
            // 4. Then wait for the AI analysis to finish
            do {
                let aiResult = try await aiAnalysisTask
                await MainActor.run {
                    if let result = aiResult {
                        self.clothingName = "\(result.color) \(result.type)"
                        self.detectedType = result.type
                        self.detectedColor = result.color
                        self.detectedBrand = result.brand
                        self.detectedLength = result.length
                        self.detectedPattern = result.pattern
                        
                        var newTags: [String] = []
                        if !result.color.isEmpty { newTags.append(result.color) }
                        if !result.type.isEmpty { newTags.append(result.type) }
                        if !result.pattern.isEmpty && result.pattern != "Einfarbig" && result.pattern != "Solid" { newTags.append(result.pattern) }
                        if !result.brand.isEmpty && result.brand != "Unbekannt" && result.brand != "Unknown" { newTags.append(result.brand) }
                        if !result.length.isEmpty && result.length != "N/A" { newTags.append(result.length) }
                        
                        for tag in result.tags {
                            if !newTags.contains(tag) && !tag.isEmpty {
                                newTags.append(tag)
                            }
                        }
                        self.tags = newTags
                        
                        if let categoryEnum = ClothingCategory(rawValue: result.category) {
                            self.selectedCategory = categoryEnum
                        }
                        
                        if let weatherEnum = WeatherSuitability(rawValue: result.weatherSuitability) {
                            self.selectedWeather = weatherEnum
                        }
                    }
                    isProcessingAndAnalyzing = false
                    // Go to review screen automatically
                    nextStep()
                }
            } catch {
                // AI Analysis failed in onboarding - silently proceed with local details!
                await MainActor.run {
                    isProcessingAndAnalyzing = false
                    nextStep()
                }
            }
        }
    }
    
    // MARK: - Saving first clothing item
    
    private func saveClothingItem() {
        guard !clothingName.isEmpty else { return }
        HapticHelper.triggerSuccess()
        
        wardrobeViewModel.addClothingItem(
            name: clothingName,
            category: selectedCategory,
            weatherType: selectedWeather,
            image: inputImage,
            color: detectedColor.isEmpty ? nil : detectedColor,
            type: detectedType.isEmpty ? nil : detectedType,
            length: detectedLength.isEmpty ? nil : detectedLength,
            brand: detectedBrand.isEmpty ? nil : detectedBrand,
            pattern: detectedPattern.isEmpty ? nil : detectedPattern,
            tags: tags
        )
        
        hasAddedFirstItem = true
        nextStep()
    }
    
    // MARK: - Onboarding Completion
    
    private func finishOnboarding() async {
        isCompleting = true
        completeError = nil
        do {
            try await authService.completeOnboarding()
            // Reset onboarding step for future resets / logouts
            currentStep = 0
        } catch {
            completeError = error.localizedDescription
            isCompleting = false
        }
    }
    
    // MARK: - Helper Views & Functions
    
    private func reviewAttributeRow(label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))
            Spacer()
            TextField("Unbekannt", text: text)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.green)
                .multilineTextAlignment(.trailing)
                .frame(width: 140)
        }
    }
    
    private func upperSensitivityBinding(for area: UpperArea) -> Binding<TemperatureSensitivity> {
        switch area {
        case .head: return $headSensitivity
        case .arms: return $armsSensitivity
        case .torso: return $torsoSensitivity
        }
    }
    
    private func lowerSensitivityBinding(for area: LowerArea) -> Binding<TemperatureSensitivity> {
        switch area {
        case .pelvis: return $pelvisSensitivity
        case .legs: return $legsSensitivity
        case .feet: return $feetSensitivity
        }
    }
    
    private func upperDescription(for area: UpperArea) -> String {
        switch area {
        case .head: return "Mützen, Caps & Schals".localized
        case .arms: return "Ärmellänge bei Shirts & Jacken".localized
        case .torso: return "Unterhemden & Lagen-Dicke".localized
        }
    }
    
    private func lowerDescription(for area: LowerArea) -> String {
        switch area {
        case .pelvis: return "Gesäß- und Intimbereich-Wärme".localized
        case .legs: return "Hosen-Dicke & kurze vs. lange Hosen".localized
        case .feet: return "Dicke Sohlen & Socken-Typen".localized
        }
    }
    
    private func howItWorksRow(number: String, title: String, desc: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                SketchyCircle(wobble: 1.2, frequency: 3)
                    .stroke(color, lineWidth: 1.5)
                    .frame(width: 36, height: 36)
                
                Text(number)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title.localized)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                Text(desc.localized)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.03))
                SketchyRectangle(wobble: 1.0, overshoot: 3)
                    .stroke(color.opacity(0.25), lineWidth: 1.2)
            }
        )
    }
    
    // Interactive upper body sketch
    private var upperBodySketch: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let cx = w / 2
            
            ZStack {
                SketchyRectangle(wobble: 1.0, overshoot: 4)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                
                // Head
                ZStack {
                    Circle()
                        .fill(headSensitivity.color.opacity(selectedAreaUpper == .head ? 0.35 : 0.15))
                        .frame(width: 32, height: 32)
                        .position(x: cx, y: 35)
                    SketchyCircle(wobble: 1.4, frequency: 4)
                        .stroke(selectedAreaUpper == .head ? .orange : headSensitivity.color.opacity(0.8), lineWidth: selectedAreaUpper == .head ? 2.5 : 1.2)
                        .frame(width: 32, height: 32)
                        .position(x: cx, y: 35)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaUpper = .head
                }
                
                // Torso
                ZStack {
                    Rectangle()
                        .fill(torsoSensitivity.color.opacity(selectedAreaUpper == .torso ? 0.35 : 0.15))
                        .frame(width: 44, height: 65)
                        .position(x: cx, y: 95)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedAreaUpper == .torso ? .orange : torsoSensitivity.color.opacity(0.8), lineWidth: selectedAreaUpper == .torso ? 2.5 : 1.2)
                        .frame(width: 44, height: 65)
                        .position(x: cx, y: 95)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaUpper = .torso
                }
                
                // Arms
                ZStack {
                    // Left Arm
                    Rectangle()
                        .fill(armsSensitivity.color.opacity(selectedAreaUpper == .arms ? 0.35 : 0.15))
                        .frame(width: 12, height: 60)
                        .position(x: cx - 34, y: 95)
                    SketchyRectangle(wobble: 1.1, overshoot: 2)
                        .stroke(selectedAreaUpper == .arms ? .orange : armsSensitivity.color.opacity(0.8), lineWidth: selectedAreaUpper == .arms ? 2.0 : 1.0)
                        .frame(width: 12, height: 60)
                        .position(x: cx - 34, y: 95)
                    
                    // Right Arm
                    Rectangle()
                        .fill(armsSensitivity.color.opacity(selectedAreaUpper == .arms ? 0.35 : 0.15))
                        .frame(width: 12, height: 60)
                        .position(x: cx + 34, y: 95)
                    SketchyRectangle(wobble: 1.1, overshoot: 2)
                        .stroke(selectedAreaUpper == .arms ? .orange : armsSensitivity.color.opacity(0.8), lineWidth: selectedAreaUpper == .arms ? 2.0 : 1.0)
                        .frame(width: 12, height: 60)
                        .position(x: cx + 34, y: 95)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaUpper = .arms
                }
            }
        }
    }
    
    // Interactive lower body sketch
    private var lowerBodySketch: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let cx = w / 2
            
            ZStack {
                SketchyRectangle(wobble: 1.0, overshoot: 4)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                
                // Pelvis
                ZStack {
                    Rectangle()
                        .fill(pelvisSensitivity.color.opacity(selectedAreaLower == .pelvis ? 0.35 : 0.15))
                        .frame(width: 44, height: 24)
                        .position(x: cx, y: 35)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedAreaLower == .pelvis ? .orange : pelvisSensitivity.color.opacity(0.8), lineWidth: selectedAreaLower == .pelvis ? 2.5 : 1.2)
                        .frame(width: 44, height: 24)
                        .position(x: cx, y: 35)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaLower = .pelvis
                }
                
                // Legs
                ZStack {
                    // Left Leg
                    Rectangle()
                        .fill(legsSensitivity.color.opacity(selectedAreaLower == .legs ? 0.35 : 0.15))
                        .frame(width: 14, height: 95)
                        .position(x: cx - 13, y: 100)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedAreaLower == .legs ? .orange : legsSensitivity.color.opacity(0.8), lineWidth: selectedAreaLower == .legs ? 2.2 : 1.2)
                        .frame(width: 14, height: 95)
                        .position(x: cx - 13, y: 100)
                    
                    // Right Leg
                    Rectangle()
                        .fill(legsSensitivity.color.opacity(selectedAreaLower == .legs ? 0.35 : 0.15))
                        .frame(width: 14, height: 95)
                        .position(x: cx + 13, y: 100)
                    SketchyRectangle(wobble: 1.2, overshoot: 2)
                        .stroke(selectedAreaLower == .legs ? .orange : legsSensitivity.color.opacity(0.8), lineWidth: selectedAreaLower == .legs ? 2.2 : 1.2)
                        .frame(width: 14, height: 95)
                        .position(x: cx + 13, y: 100)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaLower = .legs
                }
                
                // Feet
                ZStack {
                    // Left Foot
                    Rectangle()
                        .fill(feetSensitivity.color.opacity(selectedAreaLower == .feet ? 0.35 : 0.15))
                        .frame(width: 16, height: 10)
                        .position(x: cx - 14, y: 160)
                    SketchyRectangle(wobble: 1.0, overshoot: 1)
                        .stroke(selectedAreaLower == .feet ? .orange : feetSensitivity.color.opacity(0.8), lineWidth: selectedAreaLower == .feet ? 2.0 : 1.0)
                        .frame(width: 16, height: 10)
                        .position(x: cx - 14, y: 160)
                    
                    // Right Foot
                    Rectangle()
                        .fill(feetSensitivity.color.opacity(selectedAreaLower == .feet ? 0.35 : 0.15))
                        .frame(width: 16, height: 10)
                        .position(x: cx + 14, y: 160)
                    SketchyRectangle(wobble: 1.0, overshoot: 1)
                        .stroke(selectedAreaLower == .feet ? .orange : feetSensitivity.color.opacity(0.8), lineWidth: selectedAreaLower == .feet ? 2.0 : 1.0)
                        .frame(width: 16, height: 10)
                        .position(x: cx + 14, y: 160)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticHelper.triggerLight()
                    selectedAreaLower = .feet
                }
            }
        }
    }
}

struct MascotDialogueView: View {
    let text: String
    let bubbleColor: Color
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            SecretMascotView(isStatic: true)
                .frame(width: 70, height: 70)
                .background(
                    ZStack {
                        SketchyCircle(wobble: 1.1, frequency: 3)
                            .stroke(bubbleColor.opacity(0.4), lineWidth: 1.2)
                        Circle()
                            .fill(Color.white.opacity(0.02))
                    }
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(text.localized)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)
                    .lineSpacing(4)
                    .padding(14)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(bubbleColor.opacity(0.08))
                            SketchyRectangle(wobble: 1.0, overshoot: 3)
                                .stroke(bubbleColor.opacity(0.6), lineWidth: 1.2)
                        }
                    )
            }
        }
        .padding(.horizontal, 4)
    }
}
