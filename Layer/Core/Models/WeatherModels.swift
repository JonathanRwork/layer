import Foundation
import SwiftUI

// --- Clothing Advice ---
struct ClothingAdvice {
    let top: String
    let bottom: String
    let shoes: String
    let outerwear: String?
    let accessory: String?
    let summary: String
    
    var topItem: ClothingItem? = nil
    var bottomItem: ClothingItem? = nil
    var shoesItem: ClothingItem? = nil
    var outerwearItem: ClothingItem? = nil
    var accessoryItem: ClothingItem? = nil
    
    static func empty() -> ClothingAdvice {
        ClothingAdvice(top: "--", bottom: "--", shoes: "--", outerwear: nil, accessory: nil, summary: "Lade Empfehlung...")
    }
}

// Unified internal model for current weather
struct WeatherData: Identifiable {
    let id = UUID()
    let providerName: String
    let temperature: Double
    let apparentTemperature: Double
    let humidity: Int
    let windSpeed: Double
    let uvIndex: Double?
    let pressure: Double?
    let visibility: Double?
    let condition: String
    let conditionCode: Int?
    
    var icon: String {
        WeatherIconMapper.map(condition: condition, code: conditionCode)
    }
    
    // --- Helper Methods for Details ---
    
    var uvLevel: String {
        guard let uv = uvIndex else { return "Keine Daten".localized }
        if uv < 3 { return "Niedrig".localized }
        if uv < 6 { return "Mittel".localized }
        if uv < 8 { return "Hoch".localized }
        if uv < 11 { return "Sehr Hoch".localized }
        return "Extrem".localized
    }
    
    var uvAdvice: String {
        guard let uv = uvIndex else { return "" }
        if uv < 3 { return "Kein Schutz erforderlich. Du kannst sicher draußen bleiben.".localized }
        if uv < 6 { return "Schutz erforderlich. Creme dich ein und trage eine Sonnenbrille.".localized }
        return "Starker Schutz erforderlich! Meide die Mittagssonne und suche Schatten.".localized
    }
    
    var beaufortScale: String {
        let speed = windSpeed
        if speed < 1 { return "Windstille".localized }
        if speed < 6 { return "Leiser Zug".localized }
        if speed < 12 { return "Leichte Brise".localized }
        if speed < 20 { return "Schwache Brise".localized }
        if speed < 29 { return "Mäßige Brise".localized }
        if speed < 39 { return "Frische Brise".localized }
        if speed < 50 { return "Starker Wind".localized }
        return "Stürmischer Wind".localized
    }
}

// Model for hourly forecast
struct HourlyForecast: Identifiable {
    let id = UUID()
    let time: Date
    let temperature: Double
    let apparentTemperature: Double
    let conditionCode: Int
    let precipitationProbability: Int
    let humidity: Int?
    let windSpeed: Double?
    let uvIndex: Double?
    let visibility: Double?
    let pressure: Double?
    
    var icon: String {
        WeatherIconMapper.map(condition: "", code: conditionCode)
    }
    
    var relativeDay: String {
        if Calendar.current.isDateInToday(time) { return "Heute".localized }
        if Calendar.current.isDateInTomorrow(time) { return "Morgen".localized }
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.shared.locale
        formatter.dateFormat = "E"
        return formatter.string(from: time)
    }
}

// Model for 7-day forecast
struct DailyForecast: Identifiable {
    let id = UUID()
    let date: Date
    let maxTemp: Double
    let minTemp: Double
    let conditionCode: Int
    var clothingAdvice: ClothingAdvice? = nil
    
    var icon: String {
        WeatherIconMapper.map(condition: "", code: conditionCode)
    }
    
    var dayName: String {
        if Calendar.current.isDateInToday(date) { return "Heute".localized }
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.shared.locale
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
}

// Model for saved locations
struct WeatherLocation: Identifiable, Codable, Equatable {
    let id: UUID
    let name: String
    let latitude: Double
    let longitude: Double
    let isCurrentLocation: Bool
    
    var displayName: String {
        if isCurrentLocation {
            return "Aktueller Standort".localized
        } else {
            return name
        }
    }
    
    static func currentLocation() -> WeatherLocation {
        WeatherLocation(id: UUID(), name: "Aktueller Standort".localized, latitude: 0, longitude: 0, isCurrentLocation: true)
    }
}

struct WeatherIconMapper {
    static func map(condition: String, code: Int?) -> String {
        if let code = code {
            switch code {
            case 0: return "sun.max.fill"
            case 1, 2, 3: return "cloud.sun.fill"
            case 45, 48: return "cloud.fog.fill"
            case 51, 53, 55, 61, 63, 65: return "cloud.rain.fill"
            case 71, 73, 75: return "cloud.snow.fill"
            case 95, 96, 99: return "cloud.bolt.fill"
            default: break
            }
        }
        
        let c = condition.lowercased()
        if c.contains("sun") || c.contains("clear") { return "sun.max.fill" }
        if c.contains("cloud") { return "cloud.fill" }
        if c.contains("rain") || c.contains("showers") { return "cloud.rain.fill" }
        if c.contains("snow") { return "cloud.snow.fill" }
        if c.contains("thunder") { return "cloud.bolt.fill" }
        if c.contains("fog") || c.contains("mist") { return "cloud.fog.fill" }
        
        return "cloud.sun.fill"
    }
}


// --- Body Temperature Sensitivity ---
enum TemperatureSensitivity: String, CaseIterable, Codable {
    case cold = "cold"       // Immer kalt
    case neutral = "neutral" // Normal
    case warm = "warm"       // Schnell warm
    
    var displayName: String {
        switch self {
        case .cold: return "Immer kalt".localized
        case .neutral: return "Normal".localized
        case .warm: return "Schnell warm".localized
        }
    }
    
    var color: Color {
        switch self {
        case .cold: return Color.blue
        case .neutral: return Color.white.opacity(0.3)
        case .warm: return Color.orange
        }
    }
    
    var emoji: String {
        switch self {
        case .cold: return "❄️"
        case .neutral: return "⚪"
        case .warm: return "🔥"
        }
    }
}

