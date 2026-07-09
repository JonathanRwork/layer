import SwiftUI

struct DailyForecastSection: View {
    @ObservedObject var viewModel: WeatherViewModel
    @Binding var selectedDetail: DetailType?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SketchedLabel(title: "7-Tage Vorhersage".localized, iconName: "calendar", color: .white.opacity(0.6), size: 14, font: .caption.bold())
            VStack(spacing: 12) {
                ForEach(viewModel.dailyForecast) { day in
                    Button { selectedDetail = .daily(day) } label: {
                        HStack {
                            Text(day.dayName).frame(width: 90, alignment: .leading)
                            SketchedIcon(name: day.icon, size: 24)
                            Spacer()
                            Text("\(Int(day.minTemp))°").foregroundColor(.white.opacity(0.6)).frame(width: 30)
                            Capsule().fill(LinearGradient(colors: [.blue, .orange], startPoint: .leading, endPoint: .trailing)).frame(width: 60, height: 4).opacity(0.3)
                            Text("\(Int(day.maxTemp))°").fontWeight(.bold).frame(width: 30)
                        }
                        .font(.subheadline).padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                    if day.id != viewModel.dailyForecast.last?.id { Divider().background(.white.opacity(0.1)) }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .yellow)
    }
}
