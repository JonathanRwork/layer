import Foundation

class ClothingAdvisor {
    static func getAdvice(data: WeatherData, hourly: [HourlyForecast], rainLookaheadHours: Int = 6, wardrobeItems: [ClothingItem] = []) -> ClothingAdvice {
        let temp = data.apparentTemperature
        let humidity = data.humidity
        let wind = data.windSpeed
        let uv = data.uvIndex ?? 0
        let isRainy = hourly.prefix(rainLookaheadHours).contains { $0.precipitationProbability > 40 }
        
        // Load body temperature sensitivities from UserDefaults
        let headSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_headNeckShoulders") ?? "neutral"
        let armsSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_armsUnderarms") ?? "neutral"
        let torsoSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_chestBackBelly") ?? "neutral"
        let pelvisSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_buttIntimate") ?? "neutral"
        let legsSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_thighCalf") ?? "neutral"
        let feetSensitivity = UserDefaults.standard.string(forKey: "bodyTemp_footSoleHeel") ?? "neutral"
        
        // 1. Determine Target Weather Suitability based on general temperature
        var baseSuitability: WeatherSuitability
        if temp > 22 {
            baseSuitability = .hot
        } else if temp > 15 {
            baseSuitability = .mild
        } else if temp > 5 {
            baseSuitability = .cold
        } else {
            baseSuitability = .freezing
        }
        
        // Adjust category suitabilities based on body part sensitivities
        var topSuitability = baseSuitability
        var bottomSuitability = baseSuitability
        var shoesSuitability = baseSuitability
        var outerwearSuitability = baseSuitability
        var accessorySuitability = baseSuitability
        
        // Torso sensitivity adjusts Top and Outerwear
        if torsoSensitivity == "cold" {
            if topSuitability == .hot { topSuitability = .mild }
            else if topSuitability == .mild { topSuitability = .cold }
            else if topSuitability == .cold { topSuitability = .freezing }
            
            if outerwearSuitability == .mild { outerwearSuitability = .cold }
            else if outerwearSuitability == .cold { outerwearSuitability = .freezing }
        } else if torsoSensitivity == "warm" {
            if topSuitability == .freezing { topSuitability = .cold }
            else if topSuitability == .cold { topSuitability = .mild }
            else if topSuitability == .mild { topSuitability = .hot }
            
            if outerwearSuitability == .freezing { outerwearSuitability = .cold }
            else if outerwearSuitability == .cold { outerwearSuitability = .mild }
        }
        
        // Legs sensitivity adjusts Bottom
        if legsSensitivity == "cold" {
            if bottomSuitability == .hot { bottomSuitability = .mild }
            else if bottomSuitability == .mild { bottomSuitability = .cold }
            else if bottomSuitability == .cold { bottomSuitability = .freezing }
        } else if legsSensitivity == "warm" {
            if bottomSuitability == .freezing { bottomSuitability = .cold }
            else if bottomSuitability == .cold { bottomSuitability = .mild }
            else if bottomSuitability == .mild { bottomSuitability = .hot }
        }
        
        // Feet sensitivity adjusts Shoes
        if feetSensitivity == "cold" {
            if shoesSuitability == .hot { shoesSuitability = .mild }
            else if shoesSuitability == .mild { shoesSuitability = .cold }
            else if shoesSuitability == .cold { shoesSuitability = .freezing }
        } else if feetSensitivity == "warm" {
            if shoesSuitability == .freezing { shoesSuitability = .cold }
            else if shoesSuitability == .cold { shoesSuitability = .mild }
            else if shoesSuitability == .mild { shoesSuitability = .hot }
        }
        
        // Head sensitivity adjusts Accessory
        if headSensitivity == "cold" {
            if accessorySuitability == .mild { accessorySuitability = .cold }
            else if accessorySuitability == .cold { accessorySuitability = .freezing }
        }
        
        // Helper to find the best item in the user's scanned wardrobe
        func findBestItem(category: ClothingCategory, target: WeatherSuitability, secondary: WeatherSuitability? = nil) -> ClothingItem? {
            let matches = wardrobeItems.filter { $0.category == category }
            
            // Try exact match
            if let exact = matches.first(where: { $0.weatherType == target }) {
                return exact
            }
            
            // Try rainy override if applicable
            if isRainy, let rainMatch = matches.first(where: { $0.weatherType == .rainy }) {
                return rainMatch
            }
            
            // Try secondary match
            if let sec = secondary, let secMatch = matches.first(where: { $0.weatherType == sec }) {
                return secMatch
            }
            
            // Fallback: any item in this category
            return matches.first
        }
        
        let topItem = findBestItem(category: .top, target: topSuitability, secondary: topSuitability == .mild ? .hot : .cold)
        let bottomItem = findBestItem(category: .bottom, target: bottomSuitability, secondary: bottomSuitability == .mild ? .hot : .cold)
        let shoesItem = findBestItem(category: .shoes, target: isRainy ? .rainy : shoesSuitability, secondary: .mild)
        let outerwearItem = findBestItem(category: .outerwear, target: isRainy ? .rainy : outerwearSuitability, secondary: .cold)
        let accessoryItem = findBestItem(category: .accessory, target: uv > 6 ? .hot : accessorySuitability, secondary: nil)
        
        // 2. Define Default Texts if no wardrobe item exists (respecting body sensitivity)
        var topName = topItem?.name ?? ""
        var bottomName = bottomItem?.name ?? ""
        var shoesName = shoesItem?.name ?? ""
        var outerwearName = outerwearItem?.name ?? ""
        var accessoryName = accessoryItem?.name ?? ""
        var summary = ""
        
        // Tops & Outerwear fallbacks
        if topName.isEmpty {
            if temp > 28 {
                topName = (humidity > 60) ? "Leichtes Leinenhemd".localized : "Luftiges T-Shirt".localized
                if armsSensitivity == "cold" { topName = "Dünnes Langarmhemd".localized }
            } else if temp > 22 {
                topName = "T-Shirt".localized
                if armsSensitivity == "cold" { topName = "Langarmshirt".localized }
                if armsSensitivity == "warm" { topName = "Tank-Top / Achselshirt".localized }
            } else if temp > 15 {
                topName = "Langarmshirt".localized
                if armsSensitivity == "warm" { topName = "T-Shirt".localized }
                if torsoSensitivity == "cold" { topName = "Unterhemd & Langarmshirt".localized }
            } else if temp > 8 {
                topName = "Strickpulli oder Hoodie".localized
                if torsoSensitivity == "cold" { topName = "Langarmshirt & dicker Pulli".localized }
                if torsoSensitivity == "warm" { topName = "Leichter Pullover".localized }
            } else {
                topName = "Dicker Strickpulli".localized
                if torsoSensitivity == "cold" { topName = "Thermo-Unterhemd & Strickpulli".localized }
            }
        }
        
        // Outerwear logic / fallback
        if outerwearName.isEmpty {
            if isRainy {
                outerwearName = "Regenjacke".localized
            } else if temp < 5 {
                outerwearName = "Daunenjacke".localized
                if torsoSensitivity == "cold" { outerwearName = "Daunenmantel (extra warm)".localized }
            } else if temp < 12 {
                outerwearName = "Steppjacke".localized
                if torsoSensitivity == "cold" { outerwearName = "Warme Winterjacke".localized }
                if torsoSensitivity == "warm" { outerwearName = "Übergangsjacke".localized }
            } else if temp < 18 {
                outerwearName = wind > 20 ? "Übergangsjacke".localized : "Zip-Hoodie".localized
                if torsoSensitivity == "warm" && wind <= 20 { outerwearName = "" }
            } else {
                outerwearName = ""
            }
        }
        
        // Bottoms fallbacks
        if bottomName.isEmpty {
            if temp > 25 {
                bottomName = (uv > 6 || humidity > 65) ? "Lange Leinenhose".localized : "Kurze Hose".localized
                if legsSensitivity == "cold" { bottomName = "Leichte Chino-Hose".localized }
            } else if temp > 15 {
                bottomName = "Leichte Jeans oder Chino".localized
                if legsSensitivity == "warm" { bottomName = "Kurze Shorts".localized }
            } else {
                bottomName = temp < 5 ? "Thermo-Jeans".localized : "Warme Jeans".localized
                if legsSensitivity == "cold" { bottomName = "Thermo-Unterhose & dicke Jeans".localized }
                if pelvisSensitivity == "cold" { bottomName = "Lange Unterhose & Jeans".localized }
                if legsSensitivity == "warm" { bottomName = "Leichte Stoffhose".localized }
            }
        }
        
        // Shoes fallbacks
        if shoesName.isEmpty {
            if isRainy {
                shoesName = "Wasserfeste Boots".localized
            } else if temp > 26 {
                shoesName = humidity > 70 ? "Sandalen".localized : "Leichte Sneaker".localized
                if feetSensitivity == "cold" { shoesName = "Geschlossene Sneaker".localized }
            } else if temp < 5 {
                shoesName = "Gefütterte Winterschuhe".localized
                if feetSensitivity == "cold" { shoesName = "Gefütterte Boots & dicke Socken".localized }
            } else {
                shoesName = "Bequeme Sneaker".localized
                if feetSensitivity == "cold" && temp < 12 { shoesName = "Gefütterte Sneaker oder Boots".localized }
                if feetSensitivity == "warm" && temp > 15 { shoesName = "Atmungsaktive Sneaker".localized }
            }
        }
        
        // Accessories logic / fallback
        if accessoryName.isEmpty {
            if isRainy {
                accessoryName = "Regenschirm".localized
            } else if uv > 7 {
                accessoryName = "Sonnenbrille & Cap".localized
            } else if temp < 5 || (temp < 15 && headSensitivity == "cold") {
                accessoryName = "Mütze & Schal".localized
                if headSensitivity == "cold" && temp >= 10 { accessoryName = "Stirnband oder leichter Schal".localized }
            } else {
                accessoryName = ""
            }
        }
        
        // 3. Base Summary builder
        if isRainy {
            summary = "Regenrisiko! Pack die Regenjacke und einen Schirm ein.".localized
        } else if temp > 24 {
            summary = "Sehr warm und sonnig. Trag leichte, luftige Kleidung.".localized
        } else if temp > 14 {
            summary = "Angenehmes, mildes Wetter. Perfekt für einen entspannten Lagen-Look.".localized
        } else if temp > 5 {
            summary = "Kühl draußen. Zieh dir etwas Langes und eine Jacke an.".localized
        } else {
            summary = "Eisige Kälte! Schütze dich mit einer dicken Jacke und Mütze.".localized
        }
        
        // Overrides summary if wardrobe items are chosen
        var wardrobeCount = 0
        if topItem != nil { wardrobeCount += 1 }
        if bottomItem != nil { wardrobeCount += 1 }
        if shoesItem != nil { wardrobeCount += 1 }
        
        if wardrobeCount > 0 {
            let wearText = "Outfit aus deiner Garderobe: Trag dein ".localized
            let withText = " mit der ".localized
            let andText = " und ".localized
            summary = "\(wearText)\(topItem?.name ?? topName)\(withText)\(bottomItem?.name ?? bottomName)\(andText)\(shoesItem?.name ?? shoesName)."
        }
        
        // 4. Append Personalized Body Sensitivity Tips
        var tipsList: [String] = []
        if headSensitivity == "cold" && temp < 15 {
            tipsList.append("Mütze/Schal".localized)
        } else if headSensitivity == "warm" && temp > 18 {
            tipsList.append("luftiger Kragen".localized)
        }
        if armsSensitivity == "cold" && temp < 18 {
            tipsList.append("lange Ärmel".localized)
        } else if armsSensitivity == "warm" && temp > 15 {
            tipsList.append("kurze Ärmel".localized)
        }
        if torsoSensitivity == "cold" && temp < 14 {
            tipsList.append("zusätzliches Unterhemd".localized)
        }
        if pelvisSensitivity == "cold" && temp < 10 {
            tipsList.append("lange Unterhose".localized)
        }
        if legsSensitivity == "cold" && temp < 12 {
            tipsList.append("warme Hose".localized)
        } else if legsSensitivity == "warm" && temp > 12 {
            tipsList.append("kurze Hose".localized)
        }
        if feetSensitivity == "cold" && temp < 14 {
            tipsList.append("dicke Socken/Boots".localized)
        } else if feetSensitivity == "warm" && temp > 18 {
            tipsList.append("atmungsaktive Sneaker".localized)
        }
        
        if !tipsList.isEmpty {
            let zoneText = "Für deine Zonen: Empfohlen wegen ".localized
            summary += "\n\n💡 " + zoneText + tipsList.joined(separator: ", ") + "."
        }
        
        return ClothingAdvice(
            top: topName,
            bottom: bottomName,
            shoes: shoesName,
            outerwear: outerwearName.isEmpty ? nil : outerwearName,
            accessory: accessoryName.isEmpty ? nil : accessoryName,
            summary: summary,
            topItem: topItem,
            bottomItem: bottomItem,
            shoesItem: shoesItem,
            outerwearItem: outerwearItem,
            accessoryItem: accessoryItem
        )
    }
    
    static func getDailyAdvice(day: DailyForecast, hourly: [HourlyForecast], wardrobeItems: [ClothingItem] = []) -> ClothingAdvice {
        let midday = hourly.first(where: { Calendar.current.component(.hour, from: $0.time) == 12 }) ?? hourly.first
        let temp = day.maxTemp
        let humidity = midday?.humidity ?? 50
        let wind = midday?.windSpeed ?? 10
        let uv = midday?.uvIndex ?? 0
        
        let pseudoData = WeatherData(
            providerName: "Forecast",
            temperature: temp,
            apparentTemperature: midday?.apparentTemperature ?? temp,
            humidity: humidity,
            windSpeed: wind,
            uvIndex: uv,
            pressure: nil,
            visibility: nil,
            condition: "",
            conditionCode: day.conditionCode
        )
        
        return getAdvice(data: pseudoData, hourly: hourly, rainLookaheadHours: hourly.count, wardrobeItems: wardrobeItems)
    }
}
