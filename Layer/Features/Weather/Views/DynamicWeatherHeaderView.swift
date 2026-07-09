import SwiftUI

struct DynamicWeatherHeaderView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var timeTravelStore: TimeTravelStore
    
    var body: some View {
        VStack(spacing: 12) {
            WeatherOrbitVisual(viewModel: viewModel, timeTravelStore: timeTravelStore)
                .shadow(color: .black.opacity(0.2), radius: 10)
            
            HStack(spacing: 10) {
                if let apparent = viewModel.activeApparentTemperature(offset: timeTravelStore.offset) {
                    Text("\("Gefühlt".localized) \(Int(apparent))°")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white.opacity(0.06))
                                SketchyRectangle(wobble: 1.0, overshoot: 2)
                                    .stroke(Color.white.sketchTinted().opacity(0.2), lineWidth: 1.0)
                            }
                        )
                }
                
                if timeTravelStore.offset != nil {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            timeTravelStore.offset = nil
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10, weight: .bold))
                            Text("Echtzeit".localized)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white.opacity(0.08))
                                SketchyRectangle(wobble: 1.0, overshoot: 2)
                                    .stroke(Color.yellow.sketchTinted().opacity(0.4), lineWidth: 1.2)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, -6)
        }
    }
}
