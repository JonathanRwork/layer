import Foundation
import SwiftUI

// --- Pollen Data ---
struct PollenData: Identifiable {
    let id = UUID()
    let name: String
    let value: Int // 0 to 5 (mapped from API concentrations)
    let category: PollenCategory
    
    enum PollenCategory: String {
        case birch = "Birke"
        case grass = "Gräser"
        case mugwort = "Beifuß"
        case olive = "Olive"
        case ragweed = "Ambrosia"
        case alder = "Erle"
        case hazel = "Hasel"
    }
    
    var levelDescription: String {
        switch value {
        case 0: return "Keine"
        case 1: return "Sehr niedrig"
        case 2: return "Niedrig"
        case 3: return "Mäßig"
        case 4: return "Stark"
        case 5: return "Sehr stark"
        default: return "Unbekannt"
        }
    }
    
    var season: String {
        switch category {
        case .birch: return "März - Mai"
        case .grass: return "Mai - September"
        case .mugwort: return "Juli - September"
        case .olive: return "Mai - Juli"
        case .ragweed: return "August - Oktober"
        case .alder: return "Januar - April"
        case .hazel: return "Januar - März"
        }
    }
    
    var info: String {
        switch category {
        case .birch: return "Häufigster Auslöser für Baumpollen-Allergie."
        case .grass: return "Hauptursache für Heuschnupfen im Sommer."
        case .mugwort: return "Wichtiger Spätblüher, oft Kreuzallergien."
        case .olive: return "Relevant vor allem im Mittelmeerraum."
        case .ragweed: return "Hochallergen, verbreitet sich spät im Jahr."
        case .alder: return "Frühblüher, oft erste Symptome im Jahr."
        case .hazel: return "Erster Pollenbote, oft schon ab Januar."
        }
    }
    
    var color: Color {
        switch value {
        case 0...1: return .green
        case 2...3: return .yellow
        case 4: return .orange
        case 5: return .red
        default: return .gray
        }
    }
}

// --- Open-Meteo Air Quality (Pollen) Response ---
struct OpenMeteoPollenResponse: Codable {
    let hourly: Hourly
    
    struct Hourly: Codable {
        let birch_pollen: [Double]?
        let grass_pollen: [Double]?
        let mugwort_pollen: [Double]?
        let olive_pollen: [Double]?
        let ragweed_pollen: [Double]?
        let alder_pollen: [Double]?
    }
}
