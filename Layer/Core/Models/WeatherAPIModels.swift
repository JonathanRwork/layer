import Foundation

// --- API Response Models ---

struct OpenMeteoResponse: Codable {
    let current_weather: CurrentWeather
    let hourly: Hourly?
    let daily: Daily?
    
    struct CurrentWeather: Codable {
        let temperature: Double
        let windspeed: Double
        let weathercode: Int
    }
    
    struct Hourly: Codable {
        let time: [String]
        let temperature_2m: [Double]
        let relativehumidity_2m: [Int]?
        let apparent_temperature: [Double]
        let windspeed_10m: [Double]?
        let weathercode: [Int]
        let precipitation_probability: [Int]
        let visibility: [Double]?
        let pressure_msl: [Double]?
        let uv_index: [Double]?
    }
    
    struct Daily: Codable {
        let time: [String]
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
        let weathercode: [Int]
        let sunrise: [String]
        let sunset: [String]
    }
}

struct OpenWeatherMapResponse: Codable {
    let main: Main
    let wind: Wind
    let weather: [Weather]
    let visibility: Double?
    
    struct Main: Codable {
        let temp: Double
        let feels_like: Double
        let humidity: Int
        let pressure: Double
    }
    struct Wind: Codable {
        let speed: Double
    }
    struct Weather: Codable {
        let main: String
        let description: String
    }
}

struct WeatherAPIResponse: Codable {
    let current: Current
    
    struct Current: Codable {
        let temp_c: Double
        let feelslike_c: Double
        let humidity: Int
        let wind_kph: Double
        let pressure_mb: Double
        let vis_km: Double
        let uv: Double
        let condition: Condition
    }
    struct Condition: Codable {
        let text: String
        let code: Int
    }
}
