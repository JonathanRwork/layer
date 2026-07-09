import SwiftUI

struct HourlyForecastSection: View {
    @ObservedObject var viewModel: WeatherViewModel
    @Binding var selectedDetail: DetailType?
    
    var body: some View {
        Button { selectedDetail = .hourly } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SketchedLabel(title: "Stündliche Vorhersage".localized, iconName: "clock", color: .white.opacity(0.6), size: 14, font: .caption.bold())
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(viewModel.hourlyForecast.prefix(24)) { hour in
                            VStack(spacing: 8) {
                                Text(hour.time, format: .dateTime.hour()).font(.caption2.bold())
                                SketchedIcon(name: hour.icon, size: 24)
                                Text("\(Int(hour.temperature))°").font(.callout.bold())
                                if hour.precipitationProbability > 0 {
                                    Text("\(hour.precipitationProbability)%")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(.cyan)
                                }
                            }
                            .frame(width: 60).padding(.vertical, 12)
                            .background(
                                ZStack {
                                    Rectangle().fill(Color.white.opacity(0.04))
                                    SketchyRectangle(wobble: 0.8, overshoot: 3)
                                        .stroke(Color.white.sketchTinted().opacity(0.18), lineWidth: 1.0)
                                }
                            )
                        }
                    }
                }
            }
            .sketchedCard(padding: 16, accentColor: .blue)
        }
        .buttonStyle(.plain)
    }
}
