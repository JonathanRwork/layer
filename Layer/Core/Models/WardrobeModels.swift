import Foundation
import SwiftUI

enum ClothingCategory: String, CaseIterable, Codable {
    case all, top, bottom, shoes, outerwear, accessory
    
    var displayName: String {
        switch self {
        case .all: return "Alle".localized
        case .top: return "Oberteile".localized
        case .bottom: return "Unterteile".localized
        case .shoes: return "Schuhe".localized
        case .outerwear: return "Jacken".localized
        case .accessory: return "Zubehör".localized
        }
    }
}

enum WeatherSuitability: String, CaseIterable, Codable {
    case freezing, cold, mild, hot, rainy
    
    var displayName: String {
        switch self {
        case .freezing: return "Eisig (< 5°C)".localized
        case .cold: return "Kalt (5-15°C)".localized
        case .mild: return "Mild (15-22°C)".localized
        case .hot: return "Heiß (> 22°C)".localized
        case .rainy: return "Regnerisch".localized
        }
    }
    
    var emoji: String {
        switch self {
        case .freezing: return "❄️"
        case .cold: return "🧣"
        case .mild: return "🌤️"
        case .hot: return "☀️"
        case .rainy: return "☔"
        }
    }
    
    var color: Color {
        switch self {
        case .freezing: return .cyan
        case .cold: return .blue
        case .mild: return .green
        case .hot: return .orange
        case .rainy: return .purple
        }
    }
}

struct ClothingItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var category: ClothingCategory
    var weatherType: WeatherSuitability
    var icon: String
    var imageName: String?
    var color: String?
    var type: String?
    var length: String?
    var brand: String?
    var pattern: String?
    var tags: [String]
    var isSample: Bool? = false
    
    enum CodingKeys: String, CodingKey {
        case id, name, category, weatherType, icon, imageName, color, type, length, brand, pattern, tags, isSample
    }
    
    init(id: UUID = UUID(), name: String, category: ClothingCategory, weatherType: WeatherSuitability, icon: String, imageName: String? = nil, color: String? = nil, type: String? = nil, length: String? = nil, brand: String? = nil, pattern: String? = nil, tags: [String] = [], isSample: Bool? = false) {
        self.id = id
        self.name = name
        self.category = category
        self.weatherType = weatherType
        self.icon = icon
        self.imageName = imageName
        self.color = color
        self.type = type
        self.length = length
        self.brand = brand
        self.pattern = pattern
        self.tags = tags
        self.isSample = isSample
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decode(String.self, forKey: .name)
        category = try container.decode(ClothingCategory.self, forKey: .category)
        weatherType = try container.decode(WeatherSuitability.self, forKey: .weatherType)
        icon = try container.decode(String.self, forKey: .icon)
        imageName = try container.decodeIfPresent(String.self, forKey: .imageName)
        color = try container.decodeIfPresent(String.self, forKey: .color)
        type = try container.decodeIfPresent(String.self, forKey: .type)
        length = try container.decodeIfPresent(String.self, forKey: .length)
        brand = try container.decodeIfPresent(String.self, forKey: .brand)
        pattern = try container.decodeIfPresent(String.self, forKey: .pattern)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        isSample = try container.decodeIfPresent(Bool.self, forKey: .isSample) ?? false
    }
}
