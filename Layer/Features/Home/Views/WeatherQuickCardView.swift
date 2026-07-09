import SwiftUI

struct WeatherQuickCardView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @Binding var selectedTab: Int
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    @State private var isIconFloating = false
    
    var body: some View {
        Button {
            hapticFeedback(.light)
            selectedTab = 1 // Go to Wetter Tab
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    SketchedIcon(name: viewModel.mainIcon, color: .white, size: 40)
                        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                        .offset(y: isIconFloating ? -2 : 2)
                        .onAppear {
                            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                                isIconFloating = true
                            }
                        }
                    Spacer()
                    if let temp = viewModel.averageTemperature {
                        Text("\(String(format: "%.0f", temp))°")
                            .font(.system(size: 32, weight: .semibold, design: .rounded))
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    if let apparent = viewModel.averageApparentTemperature {
                        Text("\("Gefühlt".localized) \(Int(apparent))°")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    Text(viewModel.conclusion)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sketchedCard(padding: 16, accentColor: .cyan)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Wetter Übersicht: \(viewModel.conclusion)")
    }
}
