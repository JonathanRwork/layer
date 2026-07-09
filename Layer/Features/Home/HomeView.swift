import SwiftUI
import CoreLocation

struct HomeView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    @Binding var selectedTab: Int
    
    @State private var isSidebarVisible = false
    @State private var selectedDetail: DetailType?
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear
                    .ignoresSafeArea()
                
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            Color.clear
                                .frame(height: 1)
                                .id("top")
                            
                            if let error = viewModel.errorMessage {
                                HStack {
                                    SketchedIcon(name: "exclamationmark.triangle.fill", color: .yellow, size: 20)
                                    Text(error)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.white)
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    Button {
                                        withAnimation { viewModel.errorMessage = nil }
                                    } label: {
                                        SketchedIcon(name: "xmark.circle.fill", color: .white.opacity(0.6), size: 16)
                                    }
                                }
                                .sketchedCard(padding: 12, accentColor: .yellow)
                                .transition(.move(edge: .top).combined(with: .opacity))
                            }
                            
                            if viewModel.isLoading {
                                HomeSkeletonLoader()
                            } else {
                                // 1. Welcome & Date Header
                                WelcomeHeaderView()
                                
                                if viewModel.selectedLocation.isCurrentLocation && viewModel.locationAuthStatus == .notDetermined {
                                    LocationPermissionOnboardingCard(viewModel: viewModel)
                                } else {
                                    // 2. Bento Grid: Weather Quick Card & Pollen Card
                                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                                        WeatherQuickCardView(viewModel: viewModel, selectedTab: $selectedTab)
                                        PollenCardView(viewModel: viewModel, selectedDetail: $selectedDetail)
                                    }
                                }
                                
                                // 3. Outfit of the Day (Interactive & Large)
                                OutfitOfTheDayView(viewModel: viewModel, wardrobeViewModel: wardrobeViewModel, selectedTab: $selectedTab)
                                
                                // 3.5. AI recommendations (sunscreen, umbrella, accessories)
                                AIRecommendationsView(viewModel: viewModel)
                                
                                // 4. Wardrobe Stats & Quick Access
                                WardrobeStatsCardView(wardrobeViewModel: wardrobeViewModel)
                                
                                // 5. Fashion Trends & News
                                FashionTrendsCardView(viewModel: viewModel)
                            }
                        }
                        .padding()
                    }
                    .refreshable {
                        hapticFeedback(.medium)
                        refresh()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ScrollToTop"))) { notification in
                        if let tab = notification.object as? Int, tab == 0 {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                proxy.scrollTo("top", anchor: .top)
                            }
                        }
                    }
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Button {
                        hapticFeedback(.light)
                        isSidebarVisible.toggle()
                    } label: {
                        HStack(spacing: 6) {
                            Text(viewModel.selectedLocation.displayName)
                                .font(.system(.headline, design: .rounded))
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                    }
                }
            }
            .clearHostingBackground()
            .sheet(isPresented: $isSidebarVisible) {
                LocationSidebarView(isPresented: $isSidebarVisible, viewModel: viewModel)
            }
            .sheet(item: $selectedDetail) { detail in
                WeatherDetailView(type: detail, viewModel: viewModel)
            }
        }
        .clearHostingBackground()
        .preferredColorScheme(.dark)
        .onAppear {
            NotificationManager.shared.requestPermission()
        }
    }
    
    private func refresh() {
        viewModel.refreshSelectedLocation()
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
}
