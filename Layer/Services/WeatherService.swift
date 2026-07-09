import Foundation
import CoreLocation
import FirebaseFunctions

enum WeatherError: Error {
    case invalidURL
    case noData
}

class WeatherService {
    
    func fetchAllWeather(lat: Double, lon: Double) async throws -> (current: [WeatherData], hourly: [HourlyForecast], daily: [DailyForecast], pollen: [PollenData]) {
        try InputValidator.validateCoordinates(lat: lat, lon: lon)
        async let weather = fetchWeatherData(lat: lat, lon: lon)
        async let pollen = fetchPollenData(lat: lat, lon: lon)
        
        let (current, hourly, daily) = try await weather
        let pollenResults = await pollen
        
        return (current: current, hourly: hourly, daily: daily, pollen: pollenResults)
    }
    
    private func fetchWeatherData(lat: Double, lon: Double) async throws -> (current: [WeatherData], hourly: [HourlyForecast], daily: [DailyForecast]) {
        async let openMeteo = try? fetchOpenMeteo(lat: lat, lon: lon)
        async let openWeatherMap = try? fetchOpenWeatherMap(lat: lat, lon: lon)
        async let weatherAPI = try? fetchWeatherAPI(lat: lat, lon: lon)
        
        let om = await openMeteo
        let owm = await openWeatherMap
        let wapi = await weatherAPI
        
        let currentResults = [om?.current, owm, wapi].compactMap { $0 }
        if currentResults.isEmpty { throw WeatherError.noData }
        
        return (current: currentResults, hourly: om?.hourly ?? [], daily: om?.daily ?? [])
    }
    
    private func fetchPollenData(lat: Double, lon: Double) async -> [PollenData] {
        guard (try? InputValidator.validateCoordinates(lat: lat, lon: lon)) != nil else { return [] }
        var components = URLComponents(string: "https://air-quality-api.open-meteo.com/v1/air-quality")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(lat)"),
            URLQueryItem(name: "longitude", value: "\(lon)"),
            URLQueryItem(name: "hourly", value: "birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen,alder_pollen"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        
        guard let url = components.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let response = try? JSONDecoder().decode(OpenMeteoPollenResponse.self, from: data) else { return [] }
        
        var results: [PollenData] = []
        let h = response.hourly
        
        // Accurate scientific mapping for Central Europe (Grains/m^3)
        func mapBirch(_ v: Double?) -> Int {
            guard let v = v else { return 0 }
            if v < 1 { return 0 }
            if v < 10 { return 1 }
            if v < 50 { return 2 }
            if v < 150 { return 3 }
            if v < 300 { return 4 }
            return 5
        }
        
        func mapGrass(_ v: Double?) -> Int {
            guard let v = v else { return 0 }
            if v < 1 { return 0 }
            if v < 5 { return 1 }
            if v < 20 { return 2 }
            if v < 50 { return 3 }
            if v < 100 { return 4 }
            return 5
        }
        
        results.append(PollenData(name: "Birke", value: mapBirch(h.birch_pollen?.first), category: .birch))
        results.append(PollenData(name: "Gräser", value: mapGrass(h.grass_pollen?.first), category: .grass))
        results.append(PollenData(name: "Beifuß", value: mapGrass(h.mugwort_pollen?.first), category: .mugwort))
        results.append(PollenData(name: "Olive", value: mapBirch(h.olive_pollen?.first), category: .olive))
        results.append(PollenData(name: "Ambrosia", value: mapGrass(h.ragweed_pollen?.first), category: .ragweed))
        results.append(PollenData(name: "Erle", value: mapBirch(h.alder_pollen?.first), category: .alder))
        
        return results
    }
    
    private func fetchOpenMeteo(lat: Double, lon: Double) async throws -> (current: WeatherData, hourly: [HourlyForecast], daily: [DailyForecast]) {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(lat)"),
            URLQueryItem(name: "longitude", value: "\(lon)"),
            URLQueryItem(name: "current_weather", value: "true"),
            URLQueryItem(name: "hourly", value: "temperature_2m,relativehumidity_2m,apparent_temperature,windspeed_10m,weathercode,precipitation_probability,uv_index,visibility,pressure_msl"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,weathercode,sunrise,sunset"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        
        guard let url = components.url else { throw WeatherError.invalidURL }
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        
        let current = WeatherData(
            providerName: "Open-Meteo",
            temperature: response.current_weather.temperature,
            apparentTemperature: response.current_weather.temperature,
            humidity: response.hourly?.relativehumidity_2m?.first ?? 0,
            windSpeed: response.current_weather.windspeed,
            uvIndex: response.hourly?.uv_index?.first,
            pressure: response.hourly?.pressure_msl?.first,
            visibility: response.hourly?.visibility?.first,
            condition: mapOpenMeteoCode(response.current_weather.weathercode),
            conditionCode: response.current_weather.weathercode
        )
        
        var hourlyForecasts: [HourlyForecast] = []
        if let hourly = response.hourly {
            let now = Date()
            for i in 0..<hourly.time.count {
                let date = parseDate(hourly.time[i]) ?? Date()
                if date >= Calendar.current.date(bySetting: .minute, value: 0, of: now) ?? now {
                    hourlyForecasts.append(HourlyForecast(
                        time: date,
                        temperature: hourly.temperature_2m[i],
                        apparentTemperature: hourly.apparent_temperature[i],
                        conditionCode: hourly.weathercode[i],
                        precipitationProbability: hourly.precipitation_probability[i],
                        humidity: hourly.relativehumidity_2m?[i],
                        windSpeed: hourly.windspeed_10m?[i],
                        uvIndex: hourly.uv_index?[i],
                        visibility: hourly.visibility?[i],
                        pressure: hourly.pressure_msl?[i]
                    ))
                }
                if hourlyForecasts.count >= 168 { break }
            }
        }
        
        var dailyForecasts: [DailyForecast] = []
        if let daily = response.daily {
            for i in 0..<daily.time.count {
                if let date = parseSimpleDate(daily.time[i]) {
                    dailyForecasts.append(DailyForecast(
                        date: date,
                        maxTemp: daily.temperature_2m_max[i],
                        minTemp: daily.temperature_2m_min[i],
                        conditionCode: daily.weathercode[i]
                    ))
                }
            }
        }
        
        return (current: current, hourly: hourlyForecasts, daily: dailyForecasts)
    }
    
    private func fetchOpenWeatherMap(lat: Double, lon: Double) async throws -> WeatherData {
        let result = try await Functions.functions().httpsCallable("proxyOpenWeatherMap").call(["lat": lat, "lon": lon])
        guard let dataMap = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: dataMap) else {
            throw WeatherError.noData
        }
        let decoded = try JSONDecoder().decode(OpenWeatherMapResponse.self, from: data)
        
        return WeatherData(
            providerName: "OpenWeatherMap",
            temperature: decoded.main.temp,
            apparentTemperature: decoded.main.feels_like,
            humidity: decoded.main.humidity,
            windSpeed: decoded.wind.speed * 3.6,
            uvIndex: nil,
            pressure: decoded.main.pressure,
            visibility: decoded.visibility,
            condition: decoded.weather.first?.main ?? "Unknown",
            conditionCode: nil
        )
    }
    
    private func fetchWeatherAPI(lat: Double, lon: Double) async throws -> WeatherData {
        let result = try await Functions.functions().httpsCallable("proxyWeatherAPI").call(["lat": lat, "lon": lon])
        guard let dataMap = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: dataMap) else {
            throw WeatherError.noData
        }
        let decoded = try JSONDecoder().decode(WeatherAPIResponse.self, from: data)
        
        return WeatherData(
            providerName: "WeatherAPI",
            temperature: decoded.current.temp_c,
            apparentTemperature: decoded.current.feelslike_c,
            humidity: decoded.current.humidity,
            windSpeed: decoded.current.wind_kph,
            uvIndex: decoded.current.uv,
            pressure: decoded.current.pressure_mb,
            visibility: decoded.current.vis_km * 1000,
            condition: decoded.current.condition.text,
            conditionCode: decoded.current.condition.code
        )
    }
    
    private func parseDate(_ string: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return formatter.date(from: string)
    }
    
    private func parseSimpleDate(_ string: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: string)
    }
    
    private func mapOpenMeteoCode(_ code: Int) -> String {
        switch code {
        case 0: return "Klar"
        case 1, 2, 3: return "Bewölkt"
        case 45, 48: return "Nebel"
        case 51, 53, 55: return "Nieselregen"
        case 61, 63, 65: return "Regen"
        case 71, 73, 75: return "Schnee"
        case 95, 96, 99: return "Gewitter"
        default: return "Heiter"
        }
    }
}
