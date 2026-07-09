import SwiftUI

public struct MascotOutfit {
    public var shirtStyle: String
    public var shirtColor: Color
    public var pantsStyle: String
    public var pantsColor: Color
    public var shoesStyle: String
    public var shoesColor: Color
    public var randomAccessory: String
    public var wearsSunglasses: Bool
    public var baseCapColor: Color
    public var baseCapStyle: String
    
    public static func generateRandom() -> MascotOutfit {
        let shirtStyles = ["hoodie", "shirt", "sweater"]
        let shirtColors: [Color] = [
            Color(red: 0.95, green: 0.45, blue: 0.45), // coral
            Color(red: 0.45, green: 0.85, blue: 0.75), // mint
            Color(red: 0.55, green: 0.55, blue: 0.95), // lavender
            Color(red: 0.95, green: 0.8, blue: 0.3),  // mustard
            Color(red: 0.4, green: 0.7, blue: 0.95),  // sky blue
            Color(red: 0.95, green: 0.6, blue: 0.75)  // candy pink
        ]
        
        let pantsStyles = ["jeans", "shorts", "cargos"]
        let pantsColors: [Color] = [
            Color(red: 0.2, green: 0.3, blue: 0.5),    // denim blue
            Color(red: 0.25, green: 0.25, blue: 0.28), // charcoal grey
            Color(red: 0.85, green: 0.75, blue: 0.65), // sand beige
            Color(red: 0.4, green: 0.28, blue: 0.2),   // brown
            Color(red: 0.3, green: 0.4, blue: 0.3)     // olive green
        ]
        
        let shoesColors: [Color] = [
            .white,
            Color(red: 0.95, green: 0.8, blue: 0.3),  // yellow
            Color(red: 0.95, green: 0.5, blue: 0.2),  // orange
            Color(red: 0.15, green: 0.15, blue: 0.15), // black
            Color(red: 0.8, green: 0.2, blue: 0.2)     // red
        ]
        
        let toys = ["🛹", "🎈", "🎧", "🍦", "🍎", "🌱"]
        
        let capColors: [Color] = [
            Color(red: 0.95, green: 0.45, blue: 0.45), // coral
            Color(red: 0.45, green: 0.85, blue: 0.75), // mint
            Color(red: 0.55, green: 0.55, blue: 0.95), // lavender
            Color(red: 0.95, green: 0.8, blue: 0.3),  // mustard
            Color(red: 0.4, green: 0.7, blue: 0.95),  // sky blue
            Color(red: 0.95, green: 0.6, blue: 0.75), // candy pink
            Color(red: 0.2, green: 0.3, blue: 0.5),    // blue
            Color(red: 0.15, green: 0.15, blue: 0.15), // black
            Color(red: 0.85, green: 0.75, blue: 0.65)  // beige
        ]
        let capStyles = ["baseball", "sideways", "beanie"]
        
        return MascotOutfit(
            shirtStyle: shirtStyles.randomElement() ?? "hoodie",
            shirtColor: shirtColors.randomElement() ?? .teal,
            pantsStyle: pantsStyles.randomElement() ?? "jeans",
            pantsColor: pantsColors.randomElement() ?? .gray,
            shoesStyle: "sneakers",
            shoesColor: shoesColors.randomElement() ?? .orange,
            randomAccessory: toys.randomElement() ?? "🌱",
            wearsSunglasses: Double.random(in: 0...1) < 0.3,
            baseCapColor: capColors.randomElement() ?? .orange,
            baseCapStyle: capStyles.randomElement() ?? "baseball"
        )
    }
}
