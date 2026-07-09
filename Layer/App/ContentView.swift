import SwiftUI
import FirebaseAuth

@MainActor
struct ContentView: View {
    @StateObject private var viewModel = WeatherViewModel()
    @StateObject private var wardrobeViewModel = WardrobeViewModel()
    @StateObject private var authService = AuthService.shared
    @StateObject private var languageManager = LanguageManager.shared
    @State private var selectedTab = 0
    @State private var isSplashActive = true
    @State private var isGamePresented = false
    @State private var accountTapCount = 0
    
    var body: some View {
        ZStack {
            if isSplashActive {
                SketchedLaunchScreenView(
                    isActive: $isSplashActive,
                    isWeatherLoading: viewModel.isLoading,
                    isAIClothingLoading: viewModel.isAIClothingLoading
                )
                .transition(.opacity)
                .zIndex(2)
            } else if authService.currentUser == nil || !authService.isOnboardingComplete {
                OnboardingView(wardrobeViewModel: wardrobeViewModel, weatherViewModel: viewModel)
                    .transition(.opacity)
                    .zIndex(1.1)
            } else {
                ZStack(alignment: .bottom) {
                    DynamicWeatherBackground(viewModel: viewModel, timeTravelStore: viewModel.timeTravelStore, selectedTab: selectedTab)
                        .ignoresSafeArea()
                    
                    AtmosphereOverlay()
                        .ignoresSafeArea()
                    
                    // Draw the floating circle backgrounds globally, ignoring safe areas on the top-level to prevent any status bar clipping
                    ZStack {
                        switch selectedTab {
                        case 0:
                            HomeSketchBackground()
                        case 1:
                            WeatherSketchBackground()
                        case 2:
                            WardrobeSketchBackground()
                        case 3:
                            AccountSketchBackground()
                        default:
                            EmptyView()
                        }
                    }
                    .ignoresSafeArea()
                    .animation(.spring(response: 0.34, dampingFraction: 0.82), value: selectedTab)
                    
                    ZStack {
                        switch selectedTab {
                        case 0:
                            HomeView(viewModel: viewModel, wardrobeViewModel: wardrobeViewModel, selectedTab: $selectedTab)
                                .clearHostingBackground()
                                .transition(.opacity)
                        case 1:
                            HomeWeatherView(viewModel: viewModel, timeTravelStore: viewModel.timeTravelStore)
                                .clearHostingBackground()
                                .transition(.opacity)
                        case 2:
                            WardrobeView(viewModel: viewModel, wardrobeViewModel: wardrobeViewModel)
                                .clearHostingBackground()
                                .transition(.opacity)
                        case 3:
                            AccountView(wardrobeViewModel: wardrobeViewModel, weatherViewModel: viewModel)
                                .clearHostingBackground()
                                .transition(.opacity)
                        default:
                            EmptyView()
                        }
                    }
                    .animation(.spring(response: 0.34, dampingFraction: 0.82), value: selectedTab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, 40)
                    .mask(
                        VStack(spacing: 0) {
                            Color.white
                            
                            LinearGradient(
                                colors: [.white, .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 20)
                            
                            Color.clear
                                .frame(height: 50)
                        }
                    )
                    
                    // Custom Sketched Tab Bar
                    customTabBar
                }
                .zIndex(0)
                
                if !viewModel.isGameActive {
                    GeometryReader { geo in
                        SecretMascotView(viewModel: viewModel, selectedTab: selectedTab, screenSize: geo.size)
                    }
                    .ignoresSafeArea()
                    .zIndex(0.5)
                }
            }
        }
        .id(languageManager.selectedLanguage)
        .preferredColorScheme(.dark)
        .tint(.white)
        .ignoresSafeArea(.keyboard, edges: .bottom) // Prevents keyboard from pushing tab bar up
        .font(.body)
        .onChange(of: selectedTab) { oldTab, newTab in
            if oldTab == 1 && newTab != 1 {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                    viewModel.timeTravelStore.offset = nil
                }
            }
        }
        .fullScreenCover(isPresented: $isGamePresented) {
            SubwaySurferGameView(viewModel: viewModel)
        }
    }
    

    
    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton(index: 0, title: "Home".localized, icon: "house.fill", activeColor: .orange)
            tabButton(index: 1, title: "Wetter".localized, icon: "cloud.sun.fill", activeColor: .cyan)
            tabButton(index: 2, title: "Kleiderschrank".localized, icon: "hanger", activeColor: .green)
            tabButton(index: 3, title: "Account".localized, icon: "person.crop.circle.fill", activeColor: .pink)

        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            ZStack {
                // Dark paper slate
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(white: 0.08).opacity(0.92))
                
                // Wobbly outline 1
                SketchyRectangle(wobble: 1.5, overshoot: 5)
                    .stroke(Color.white.sketchTinted().opacity(0.35), lineWidth: 1.5)
                
                // Wobbly outline 2
                SketchyRectangle(wobble: 1.0, overshoot: 7)
                    .stroke(Color.white.sketchTinted().opacity(0.18), lineWidth: 1.0)
                    .offset(x: 1, y: -1)
            }
            .drawingGroup()
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .offset(y: 35)
    }
    
    private func tabButton(index: Int, title: String, icon: String, activeColor: Color) -> some View {
        Button(action: {
            if selectedTab == index {
                NotificationCenter.default.post(name: NSNotification.Name("ScrollToTop"), object: index)
            } else {
                HapticHelper.triggerMedium()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = index
                }
            }
            
            if index == 3 {
                accountTapCount += 1
                if accountTapCount >= 5 {
                    accountTapCount = 0
                    let generator = UIImpactFeedbackGenerator(style: .heavy)
                    generator.impactOccurred()
                    isGamePresented = true
                }
            } else {
                accountTapCount = 0
            }
        }) {
            VStack(spacing: 4) {
                ZStack {
                    if selectedTab == index {
                        SketchyCircle(wobble: 1.2, frequency: 3)
                            .stroke(activeColor.sketchTinted().opacity(0.7), lineWidth: 1.5)
                            .frame(width: 38, height: 38)
                    }
                    
                    SketchedIcon(name: icon, color: selectedTab == index ? activeColor : .gray.opacity(0.6), size: 24)
                }
                .frame(height: 44)
                
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(selectedTab == index ? activeColor : .gray.opacity(0.6))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.premiumScale)
    }
}

struct DynamicWeatherBackground: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var timeTravelStore: TimeTravelStore
    var selectedTab: Int
    
    var body: some View {
        DynamicHomeWeatherBackground(viewModel: viewModel, timeTravelStore: timeTravelStore)
            .ignoresSafeArea()
    }
}


