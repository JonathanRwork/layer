import SwiftUI
import CoreLocation

struct HomeWeatherView: View {
    @ObservedObject var viewModel: WeatherViewModel
    let timeTravelStore: TimeTravelStore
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
                                loadingIndicator
                            } else if viewModel.selectedLocation.isCurrentLocation && viewModel.locationAuthStatus == .notDetermined {
                                LocationPermissionOnboardingCard(viewModel: viewModel)
                                    .padding(.vertical, 10)
                            } else {
                                // Dynamic weather header that responds to timeTravelStore changes
                                DynamicWeatherHeaderView(viewModel: viewModel, timeTravelStore: timeTravelStore)
                                
                                HourlyForecastSection(viewModel: viewModel, selectedDetail: $selectedDetail)
                                
                                DailyForecastSection(viewModel: viewModel, selectedDetail: $selectedDetail)
                                
                                BentoMetricsGrid(viewModel: viewModel, selectedDetail: $selectedDetail)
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
                        if let tab = notification.object as? Int, tab == 1 {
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
                    .presentationBackground(.clear)
            }
            .fullScreenCover(isPresented: $viewModel.showPaywall) {
                CustomPaywallView()
            }
        }
        .clearHostingBackground()
        .preferredColorScheme(.dark)
        .onDisappear {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                timeTravelStore.offset = nil
            }
        }
    }
    
    private func refresh() {
        viewModel.refreshSelectedLocation()
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    private var loadingIndicator: some View {
        VStack(spacing: 20) {
            // Skeleton Header
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 140, height: 24)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.05))
                    .frame(width: 220, height: 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .shimmering()
            
            // Skeleton Card 1
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 50, height: 50)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 80, height: 20)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.05))
                            .frame(width: 150, height: 12)
                    }
                }
            }
            .sketchedCard(padding: 16, accentColor: .white.opacity(0.15))
            .shimmering()
            
            // Skeleton Card 2
            VStack(alignment: .leading, spacing: 12) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 120, height: 16)
                
                HStack(spacing: 12) {
                    ForEach(0..<4) { _ in
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 80)
                    }
                }
            }
            .sketchedCard(padding: 16, accentColor: .white.opacity(0.15))
            .shimmering()
        }
        .padding(.vertical, 20)
    }
}

