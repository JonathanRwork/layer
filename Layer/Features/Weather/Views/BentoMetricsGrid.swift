import SwiftUI

struct BentoMetricsGrid: View {
    @ObservedObject var viewModel: WeatherViewModel
    @Binding var selectedDetail: DetailType?
    
    private var uvDescription: String {
        let uv = viewModel.averageUVIndex ?? 0
        return uv < 3 ? "Niedrig".localized : (uv < 6 ? "Mittel".localized : "Hoch".localized)
    }
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
            MetricTile(title: "UV-INDEX".localized, value: "\(Int(viewModel.averageUVIndex ?? 0))", subtitle: uvDescription, icon: "sun.max.fill") { selectedDetail = .uv }
            MetricTile(title: "LUFTFEUCHTE".localized, value: "\(viewModel.averageHumidity ?? 0)%", subtitle: "Aktuelle Feuchte".localized, icon: "humidity.fill") { selectedDetail = .humidity }
            MetricTile(title: "WIND".localized, value: "\(Int(viewModel.averageWindSpeed ?? 0))", unit: "km/h", subtitle: viewModel.weatherResults.first?.beaufortScale ?? "", icon: "wind") { selectedDetail = .wind }
            MetricTile(title: "SICHTWEITE".localized, value: "\(Int((viewModel.averageVisibility ?? 0) / 1000))", unit: "km", subtitle: "Gute Sicht".localized, icon: "eye.fill") { selectedDetail = .visibility }
            MetricTile(title: "LUFTDRUCK".localized, value: "\(Int(viewModel.averagePressure ?? 0))", unit: "hPa", subtitle: "Stabil".localized, icon: "gauge.with.dots.needle.bottom.100percent") { selectedDetail = .pressure }
            MetricTile(title: "REGEN".localized, value: "\(viewModel.hourlyForecast.map { $0.precipitationProbability }.max() ?? 0)", unit: "%", subtitle: "Risiko heute".localized, icon: "drop.fill") { selectedDetail = .rain }
        }
    }
}
