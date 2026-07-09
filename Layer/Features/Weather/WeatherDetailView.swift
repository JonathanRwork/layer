import SwiftUI
import Charts

enum DetailType: Identifiable {
    case uv, humidity, wind, visibility, pressure, hourly, clothing, pollen, rain, daily(DailyForecast)
    var id: String {
        switch self {
        case .uv: return "uv"
        case .humidity: return "humidity"
        case .wind: return "wind"
        case .visibility: return "visibility"
        case .pressure: return "pressure"
        case .hourly: return "hourly"
        case .clothing: return "clothing"
        case .pollen: return "pollen"
        case .rain: return "rain"
        case .daily(let day): return "daily-\(day.id)"
        }
    }
}

struct WeatherDetailView: View {
    let type: DetailType
    let viewModel: WeatherViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var hoverDate: Date? = nil
    
    private var chartForecastData: [HourlyForecast] {
        Array(viewModel.hourlyForecast.prefix(24))
    }
    
    private var chartXDomain: ClosedRange<Date> {
        let first = chartForecastData.first?.time ?? Date()
        let last = chartForecastData.last?.time ?? Date()
        return first...last
    }
    
    private func snappedHoverDate(for date: Date?) -> Date? {
        guard let date = date else { return nil }
        
        // Clamp the date between the first and last forecast time to prevent selection going out of bounds
        guard let firstTime = chartForecastData.first?.time,
              let lastTime = chartForecastData.last?.time else { return date }
        
        let clampedDate = Swift.max(firstTime, Swift.min(lastTime, date))
        
        let calendar = Calendar.current
        let minutes = calendar.component(.minute, from: clampedDate)
        let seconds = calendar.component(.second, from: clampedDate)
        let remainder = minutes % 15
        let adjustment: TimeInterval
        if remainder < 8 {
            adjustment = -Double(remainder) * 60.0
        } else {
            adjustment = Double(15 - remainder) * 60.0
        }
        let snappedDate = clampedDate.addingTimeInterval(adjustment - Double(seconds)).addingTimeInterval(-Double(calendar.component(.nanosecond, from: clampedDate)) / 1_000_000_000.0)
        
        // Ensure final snapped date is also safely clamped within the forecast bounds
        return Swift.max(firstTime, Swift.min(lastTime, snappedDate))
    }
    
    private func interpolatedValue(for date: Date, getValue: (HourlyForecast) -> Double) -> Double {
        let calendar = Calendar.current
        let hourDate = calendar.date(bySettingHour: calendar.component(.hour, from: date), minute: 0, second: 0, of: date) ?? date
        
        guard let index = chartForecastData.firstIndex(where: { abs($0.time.timeIntervalSince(hourDate)) < 1800 }) else {
            if let closest = chartForecastData.min(by: { abs($0.time.timeIntervalSince(date)) < abs($1.time.timeIntervalSince(date)) }) {
                return getValue(closest)
            }
            return 0.0
        }
        
        let f1 = chartForecastData[index]
        let v1 = getValue(f1)
        
        if index >= chartForecastData.count - 1 {
            return v1
        }
        
        let f2 = chartForecastData[index + 1]
        let v2 = getValue(f2)
        
        let minutes = Double(calendar.component(.minute, from: date))
        let fraction = minutes / 60.0
        
        return v1 + (v2 - v1) * fraction
    }
    
    private func chartTooltip(time: Date, value: String) -> some View {
        VStack(spacing: 2) {
            Text(time, format: .dateTime.hour().minute())
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(.black.opacity(0.85))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
        }
    }
    
    private var selectedTime: Date {
        // Find the closest forecast item to the time travel offset
        let offsetHours = Int(viewModel.timeTravelStore.offset ?? 0.0)
        let targetDate = Calendar.current.date(byAdding: .hour, value: offsetHours, to: Date()) ?? Date()
        // Try to match exact time, or fallback to the offset addition
        let matched = viewModel.hourlyForecast.first(where: { abs($0.time.timeIntervalSince(targetDate)) < 1800 })?.time ?? targetDate
        
        // Clamp to chart domain range to prevent misalignment at the start/end edges
        guard let firstTime = chartForecastData.first?.time,
              let lastTime = chartForecastData.last?.time else { return matched }
        return Swift.max(firstTime, Swift.min(lastTime, matched))
    }
    
    private var uvDomain: ClosedRange<Double> {
        let values = chartForecastData.compactMap { $0.uvIndex }
        let minVal = values.min() ?? 0
        let maxVal = values.max() ?? 5
        return Swift.max(0, minVal)...Swift.max(1, maxVal + 1)
    }
    
    private var humidityDomain: ClosedRange<Double> {
        let values = chartForecastData.compactMap { $0.humidity }.map { Double($0) }
        let minVal = values.min() ?? 0
        let maxVal = values.max() ?? 100
        return Swift.max(0, minVal - 5)...Swift.min(100, maxVal + 5)
    }
    
    private var windDomain: ClosedRange<Double> {
        let values = chartForecastData.compactMap { $0.windSpeed }
        let minVal = values.min() ?? 0
        let maxVal = values.max() ?? 10
        return Swift.max(0, minVal - 2)...(maxVal + 4)
    }
    
    private var visibilityDomain: ClosedRange<Double> {
        let values = chartForecastData.compactMap { $0.visibility }.map { $0 / 1000.0 }
        let minVal = values.min() ?? 0
        let maxVal = values.max() ?? 10
        return Swift.max(0, minVal - 1)...(maxVal + 2)
    }
    
    private var pressureDomain: ClosedRange<Double> {
        let values = chartForecastData.compactMap { $0.pressure }
        let minVal = values.min() ?? 990
        let maxVal = values.max() ?? 1030
        return (minVal - 2)...(maxVal + 2)
    }
    
    private var rainDomain: ClosedRange<Double> {
        let values = chartForecastData.map { Double($0.precipitationProbability) }
        let maxVal = values.max() ?? 100
        return 0...Swift.max(10, maxVal)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Frost glass background to let underlying content show through luxuriously
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .ignoresSafeArea()
                
                backgroundGradient
                    .opacity(0.15)
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        content
                        Spacer(minLength: 50)
                    }
                    .padding()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fertig".localized) { dismiss() }
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private var backgroundGradient: LinearGradient {
        let temp = viewModel.averageTemperature ?? 15
        if temp > 28 { return LinearGradient(colors: [Color(hex: "FF512F"), Color(hex: "DD2476")], startPoint: .top, endPoint: .bottom) }
        else if temp > 18 { return LinearGradient(colors: [Color(hex: "2193b0"), Color(hex: "6dd5ed")], startPoint: .top, endPoint: .bottom) }
        return LinearGradient(colors: [Color(hex: "2c3e50"), Color(hex: "4ca1af")], startPoint: .top, endPoint: .bottom)
    }
    
    @ViewBuilder
    private var content: some View {
        switch type {
        case .uv: uvContent
        case .humidity: humidityContent
        case .wind: windContent
        case .visibility: visibilityContent
        case .pressure: pressureContent
        case .hourly: hourlyContent
        case .clothing: clothingContent
        case .pollen: pollenContent
        case .rain: rainContent
        case .daily(let day): dailyContent(day)
        }
    }
    
    private var title: String {
        switch type {
        case .uv: return "UV-Index".localized
        case .humidity: return "Luftfeuchtigkeit".localized
        case .wind: return "Wind".localized
        case .visibility: return "Sichtweite".localized
        case .pressure: return "Luftdruck".localized
        case .hourly: return "Stündliche Vorhersage".localized
        case .clothing: return "Outfit-Planer".localized
        case .pollen: return "Pollen-Belastung".localized
        case .rain: return "Niederschlag".localized
        case let .daily(day): return day.dayName
        }
    }
    
    // MARK: - Premium Apple-Style Metrics
    
    private var rainContent: some View {
        let maxRain = viewModel.hourlyForecast.map { $0.precipitationProbability }.max() ?? 0
        let isUnstable = viewModel.hourlyForecast.prefix(3).contains(where: { $0.precipitationProbability > 30 })
        
        let rainSummaryText: String = {
            let part1 = "Die höchste Regenwahrscheinlichkeit liegt heute bei ".localized
            let part2 = "\(maxRain)%"
            let part3 = ". In den nächsten Stunden bleibt es überwiegend ".localized
            let part4 = isUnstable ? "unbeständig".localized : "trocken".localized
            let part5 = "."
            return part1 + part2 + part3 + part4 + part5
        }()
        
        return VStack(spacing: 20) {
            appleLargeHeader(value: "\(maxRain)%", subtitle: "Max. Risiko heute".localized, unit: "")
            
            appleChartCard(title: "REGENWAHRSCHEINLICHKEIT".localized, icon: "drop.fill") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("Prozent", Double(h.precipitationProbability))
                        )
                        .foregroundStyle(LinearGradient(colors: [.cyan.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                        
                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("Prozent", Double(h.precipitationProbability))
                        )
                        .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { Double($0.precipitationProbability) })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("Prozent", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: "\(Int(value.rounded()))%")
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: rainDomain)
            }
            
            appleInfoCard(title: "Übersicht".localized, icon: "info.circle") {
                Text(rainSummaryText)
            }
        }
    }
    
    private var windContent: some View {
        VStack(spacing: 20) {
            appleLargeHeader(value: "\(Int(viewModel.averageWindSpeed ?? 0))", subtitle: viewModel.weatherResults.first?.beaufortScale ?? "Leichte Brise".localized, unit: "km/h")
            
            appleChartCard(title: "WINDGESCHWINDIGKEIT".localized, icon: "wind") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("Speed", h.windSpeed ?? 0)
                        )
                        .foregroundStyle(LinearGradient(colors: [.white.opacity(0.25), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("Speed", h.windSpeed ?? 0)
                        )
                        .foregroundStyle(.white)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { $0.windSpeed ?? 0 })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("Speed", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: "\(Int(value.rounded())) km/h")
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: windDomain)
            }
            
            appleInfoCard(title: "Details".localized, icon: "safari") {
                Text("Der Wind weht aktuell aus westlicher Richtung mit Böen von bis zu ".localized + "\(Int((viewModel.averageWindSpeed ?? 0) * 1.4)) km/h.")
            }
        }
    }
    
    private var humidityContent: some View {
        let humidity = viewModel.averageHumidity ?? 0
        let status = humidity > 70 ? "eher schwül".localized : "angenehm".localized
        let part1 = "Die aktuelle Luftfeuchtigkeit von ".localized
        let part2 = "\(humidity)%"
        let part3 = " fühlt sich bei den aktuellen Temperaturen ".localized
        let part4 = " an.".localized
        let humidityAnalysisText = part1 + part2 + part3 + status + part4
        
        return VStack(spacing: 20) {
            appleLargeHeader(value: "\(viewModel.averageHumidity ?? 0)", subtitle: "Der Taupunkt liegt bei 12°.".localized, unit: "%")
            
            appleChartCard(title: "LUFTFEUCHTIGKEIT".localized, icon: "humidity.fill") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("Feuchte", Double(h.humidity ?? 0))
                        )
                        .foregroundStyle(LinearGradient(colors: [.blue.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                        
                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("Feuchte", Double(h.humidity ?? 0))
                        )
                        .foregroundStyle(.blue)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { Double($0.humidity ?? 0) })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("Feuchte", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: "\(Int(value.rounded()))%")
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: humidityDomain)
            }
            
            appleInfoCard(title: "Analyse".localized, icon: "drop.fill") {
                Text(humidityAnalysisText)
            }
        }
    }
    
    private var pressureContent: some View {
        VStack(spacing: 20) {
            appleLargeHeader(value: "\(Int(viewModel.averagePressure ?? 0))", subtitle: "Stabil".localized, unit: "hPa")
            
            appleChartCard(title: "LUFTDRUCK".localized, icon: "gauge.with.dots.needle.bottom.100percent") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("Druck", h.pressure ?? 1013)
                        )
                        .foregroundStyle(LinearGradient(colors: [.orange.opacity(0.25), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("Druck", h.pressure ?? 1013)
                        )
                        .foregroundStyle(.orange)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { $0.pressure ?? 1013 })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("Druck", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: "\(Int(value.rounded())) hPa")
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: pressureDomain)
            }
        }
    }
    
    private var visibilityContent: some View {
        VStack(spacing: 20) {
            appleLargeHeader(value: "\(Int((viewModel.averageVisibility ?? 0) / 1000))", subtitle: "Klare Sicht".localized, unit: "km")
            
            appleChartCard(title: "SICHTWEITE".localized, icon: "eye.fill") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("Sicht", (h.visibility ?? 0) / 1000)
                        )
                        .foregroundStyle(LinearGradient(colors: [.green.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("Sicht", (h.visibility ?? 0) / 1000)
                        )
                        .foregroundStyle(.green)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { ($0.visibility ?? 0) / 1000.0 })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("Sicht", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: "\(Int(value.rounded())) km")
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: visibilityDomain)
            }
        }
    }
    
    // MARK: - Elite Custom Features (Apple Style + Twist)
    
    private var clothingContent: some View {
        let avgTemp = Int(viewModel.averageTemperature ?? 0)
        let avgWind = Int(viewModel.averageWindSpeed ?? 0)
        let tempPart = "Basierend auf Temperatur (".localized + "\(avgTemp)"
        let windPart = "°C), Wind (".localized + "\(avgWind)"
        let optPart = " km/h) und Regenrisiko haben wir dieses Setup für dich optimiert.".localized
        let clothingAnalysisText = tempPart + windPart + optPart
        
        return VStack(spacing: 25) {
            VStack(spacing: 10) {
                SketchedIcon(name: "tshirt.fill", size: 50)
                Text("Elite Outfit".localized)
                    .font(.title.bold())
                Text(viewModel.clothingAdvice.summary)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .opacity(0.8)
            }
            .padding(.top)
            
            VStack(spacing: 12) {
                appleClothingRow(label: "BASE LAYER".localized, value: viewModel.clothingAdvice.top, icon: "tshirt", item: viewModel.clothingAdvice.topItem)
                appleClothingRow(label: "BOTTOM".localized, value: viewModel.clothingAdvice.bottom, icon: "figure.walk", item: viewModel.clothingAdvice.bottomItem)
                appleClothingRow(label: "SHOES".localized, value: viewModel.clothingAdvice.shoes, icon: "shoeprints.fill", item: viewModel.clothingAdvice.shoesItem)
                if let outerwear = viewModel.clothingAdvice.outerwear {
                    appleClothingRow(label: "OUTERWEAR".localized, value: outerwear, icon: "snowflake", item: viewModel.clothingAdvice.outerwearItem)
                }
                if let accessory = viewModel.clothingAdvice.accessory {
                    appleClothingRow(label: "ACCESSORY".localized, value: accessory, icon: "sparkles", item: viewModel.clothingAdvice.accessoryItem)
                }
            }
            
            appleInfoCard(title: "Smart-Analyse".localized, icon: "brain") {
                Text(clothingAnalysisText)
            }
        }
    }
    
    private var pollenContent: some View {
        VStack(spacing: 25) {
            VStack(spacing: 10) {
                SketchedIcon(name: "leaf.fill", color: .green, size: 50)
                Text("Pollen-Belastung".localized)
                    .font(.title.bold())
                Text("Heute in ".localized + viewModel.selectedLocation.displayName)
                    .font(.subheadline)
                    .opacity(0.6)
            }
            .padding(.top)
            
            VStack(spacing: 0) {
                ForEach(viewModel.pollenResults) { pollen in
                    VStack(spacing: 0) {
                        HStack(spacing: 15) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(pollen.name).font(.headline)
                                Text(pollen.season).font(.caption).opacity(0.5)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(pollen.levelDescription).font(.subheadline.bold()).foregroundColor(pollen.color)
                                // Minimaler Progress Bar
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.1)).frame(width: 80, height: 4)
                                    RoundedRectangle(cornerRadius: 2).fill(pollen.color).frame(width: CGFloat(pollen.value) * 16, height: 4)
                                }
                            }
                        }
                        .padding(.vertical, 15)
                        
                        if pollen.id != viewModel.pollenResults.last?.id {
                            Divider().background(.white.opacity(0.1))
                        }
                    }
                }
            }
            .padding(.horizontal)
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            
            appleInfoCard(title: "Empfehlung".localized, icon: "medical.thermometer") {
                Text("Bei hoher Belastung empfiehlt es sich, abends die Haare zu waschen und Kleidung nicht im Freien zu trocknen.".localized)
            }
        }
    }
    
    // MARK: - Legacy / Others
    
    private var uvContent: some View {
        VStack(spacing: 20) {
            appleLargeHeader(value: "\(Int(viewModel.averageUVIndex ?? 0))", subtitle: viewModel.weatherResults.first?.uvLevel ?? "Niedrig", unit: "")
            
            appleChartCard(title: "UV-INDEX VERLAUF".localized, icon: "sun.max.fill") {
                Chart {
                    ForEach(chartForecastData) { h in
                        AreaMark(
                            x: .value("Zeit", h.time),
                            y: .value("UV", h.uvIndex ?? 0)
                        )
                        .foregroundStyle(LinearGradient(colors: [.purple.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                        
                        LineMark(
                            x: .value("Zeit", h.time),
                            y: .value("UV", h.uvIndex ?? 0)
                        )
                        .foregroundStyle(LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    
                    if let hoverDate = hoverDate, let snapped = snappedHoverDate(for: hoverDate) {
                        let value = interpolatedValue(for: snapped, getValue: { $0.uvIndex ?? 0 })
                        RuleMark(x: .value("Zeit", snapped))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        PointMark(
                            x: .value("Zeit", snapped),
                            y: .value("UV", value)
                        )
                        .foregroundStyle(.white)
                        .symbolSize(100)
                        .annotation(position: .top, spacing: 8) {
                            chartTooltip(time: snapped, value: String(format: "UV %.1f", value))
                        }
                    } else {
                        RuleMark(x: .value("Aktuell", selectedTime))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .chartYScale(domain: uvDomain)
            }
            
            appleInfoCard(title: "Empfehlung".localized, icon: "shield.fill") { Text(viewModel.weatherResults.first?.uvAdvice ?? "").font(.body) }
        }
    }
    
    private var hourlyContent: some View {
        LazyVStack(spacing: 12) {
            ForEach(viewModel.hourlyForecast.prefix(24)) { h in
                appleHourlyRow(h: h)
            }
        }
    }
    
    private func dailyContent(_ day: DailyForecast) -> some View {
        let dayHourly = viewModel.hourlyForecast.filter { Calendar.current.isDate($0.time, inSameDayAs: day.date) }
        
        let minTempStr = "\(Int(day.minTemp))°C"
        let maxTempStr = "\(Int(day.maxTemp))°C"
        let part1 = "Für ".localized + day.dayName
        let part2 = " werden Temperaturen zwischen ".localized + minTempStr
        let part3 = " und ".localized + maxTempStr
        let part4 = " erwartet.".localized
        let dailyOverviewText = part1 + part2 + part3 + part4
        
        return VStack(spacing: 20) {
            appleLargeHeader(value: "\(Int(day.maxTemp))°", subtitle: "Tageshöchstwert".localized, unit: "")
            
            appleInfoCard(title: "Tagesübersicht".localized, icon: "calendar") {
                Text(dailyOverviewText)
            }
            
            if let advice = day.clothingAdvice {
                VStack(alignment: .leading, spacing: 12) {
                    SketchedLabel(title: "OUTFIT-EMPFEHLUNG".localized, iconName: "tshirt.fill", color: .white.opacity(0.5), size: 14, font: .caption.bold())
                        .padding(.leading)
                    
                    VStack(spacing: 0) {
                        appleClothingRowSmall(label: "Oben".localized, value: advice.top, icon: "tshirt", item: advice.topItem)
                        Divider().background(.white.opacity(0.1)).padding(.horizontal)
                        appleClothingRowSmall(label: "Unten".localized, value: advice.bottom, icon: "figure.walk", item: advice.bottomItem)
                        Divider().background(.white.opacity(0.1)).padding(.horizontal)
                        appleClothingRowSmall(label: "Schuhe".localized, value: advice.shoes, icon: "shoeprints.fill", item: advice.shoesItem)
                        
                        if let outer = advice.outerwear {
                            Divider().background(.white.opacity(0.1)).padding(.horizontal)
                            appleClothingRowSmall(label: "Jacke".localized, value: outer, icon: "snowflake", item: advice.outerwearItem)
                        }
                        
                        if let acc = advice.accessory {
                            Divider().background(.white.opacity(0.1)).padding(.horizontal)
                            appleClothingRowSmall(label: "Extra".localized, value: acc, icon: "sparkles", item: advice.accessoryItem)
                        }
                    }
                    .background(.ultraThinMaterial)
                    .cornerRadius(20)
                    
                    Text(advice.summary)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.horizontal)
                        .padding(.top, 4)
                }
            }
            
            if !dayHourly.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SketchedLabel(title: "STÜNDLICHE DETAILS".localized, iconName: "clock", color: .white.opacity(0.5), size: 14, font: .caption.bold())
                        .padding(.leading)
                    LazyVStack(spacing: 0) {
                        ForEach(dayHourly) { h in
                            appleHourlyRow(h: h)
                            if h.id != dayHourly.last?.id {
                                Divider().background(.white.opacity(0.1)).padding(.horizontal)
                            }
                        }
                    }
                    .background(.ultraThinMaterial)
                    .cornerRadius(20)
                }
            }
        }
    }
    
    private func appleHourlyRow(h: HourlyForecast) -> some View {
        HStack {
            Text(h.time, format: .dateTime.hour().minute()).font(.headline).frame(width: 65, alignment: .leading)
            SketchedIcon(name: h.icon, size: 24).frame(width: 40)
            VStack(alignment: .leading) {
                Text("\(Int(h.temperature))°").font(.title3.bold())
                if h.precipitationProbability > 0 {
                    Text("\(h.precipitationProbability)% " + "Regen".localized).font(.system(size: 10, weight: .bold)).foregroundColor(.cyan)
                }
            }
            Spacer()
            if let uv = h.uvIndex {
                Text("UV \(Int(uv))").font(.caption.bold()).opacity(0.6)
            }
        }
        .padding()
    }
    
    // MARK: - Apple Design System Components
    
    private func appleLargeHeader(value: String, subtitle: String, unit: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.system(size: 80, weight: .thin))
                Text(unit).font(.title.weight(.light)).foregroundColor(.white.opacity(0.6))
            }
            Text(subtitle).font(.title3.weight(.medium)).opacity(0.8)
        }
        .foregroundColor(.white)
        .padding(.vertical, 20)
    }
    
    private func appleChartCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            SketchedLabel(title: title, iconName: icon, color: .white.opacity(0.5), size: 14, font: .caption.bold())
            content()
                .frame(height: 150)
                .chartXSelection(value: $hoverDate)
                .chartXScale(domain: chartXDomain)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                        AxisGridLine().foregroundStyle(.white.opacity(0.05))
                        // Removed AxisValueLabel to hide timestamps at the bottom
                    }
                }
                .chartYAxis {
                    AxisMarks { AxisGridLine().foregroundStyle(.white.opacity(0.05)); AxisValueLabel() }
                }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    private func appleInfoCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SketchedLabel(title: title, iconName: icon, color: .white.opacity(0.5), size: 14, font: .caption.bold())
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    private func appleClothingRow(label: String, value: String, icon: String, item: ClothingItem? = nil) -> some View {
        HStack(spacing: 15) {
            if let item = item, let imageName = item.imageName, let image = WardrobeStorage.loadImage(named: imageName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 45, height: 45)
                    .cornerRadius(8)
                    .shadow(radius: 2)
            } else {
                SketchedIcon(name: icon, color: .white.opacity(0.7), size: 24)
                    .frame(width: 45, height: 45)
                    .background(.white.opacity(0.05))
                    .cornerRadius(8)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text(value)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            if let item = item {
                SketchedIcon(name: item.weatherType.emoji, color: item.weatherType.color, size: 20)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(15)
    }
    
    private func appleClothingRowSmall(label: String, value: String, icon: String, item: ClothingItem? = nil) -> some View {
        HStack(spacing: 8) {
            if let item = item, let imageName = item.imageName, let image = WardrobeStorage.loadImage(named: imageName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 25, height: 25)
                    .cornerRadius(4)
                    .shadow(radius: 1)
            } else {
                SketchedIcon(name: icon, color: .white.opacity(0.7), size: 16)
                    .frame(width: 25, height: 25)
            }
            Text(label).font(.caption).foregroundColor(.white.opacity(0.5))
            Spacer()
            Text(value).font(.subheadline.bold()).foregroundColor(.white)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }
}
