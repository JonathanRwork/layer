import SwiftUI

struct AIRecommendationsView: View {
    @ObservedObject var viewModel: WeatherViewModel
    
    var body: some View {
        Group {
            if let aiAdvice = viewModel.aiClothingAdvice {
                VStack(alignment: .leading, spacing: 12) {
                    SketchedLabel(title: "STYLING & METEO EMPFEHLUNGEN".localized, iconName: "sparkles", color: .yellow, size: 14, font: .system(size: 10, weight: .bold))
                    
                    Text("Accessoire-Tipp:".localized)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.yellow)
                    
                    Text(aiAdvice.accessoriesRecommendation)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.bottom, 6)
                    
                    Divider()
                        .background(Color.white.opacity(0.1))
                    
                    Text("Tages-Empfehlungen:".localized)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.cyan)
                    
                    ForEach(aiAdvice.generalRecommendations, id: \.self) { rec in
                        HStack(alignment: .top, spacing: 8) {
                            Text("💡")
                            Text(rec)
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                }
                .sketchedCard(padding: 16, accentColor: .yellow)
            }
        }
    }
}
