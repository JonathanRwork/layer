import SwiftUI

struct FashionTrendsCardView: View {
    @ObservedObject var viewModel: WeatherViewModel
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                SketchedLabel(
                    title: "STIL & TREND INSIGHTS".localized,
                    iconName: "tag.fill",
                    color: .purple,
                    size: 14,
                    font: .system(size: 10, weight: .bold)
                )
                Spacer()
                if viewModel.isTrendsLoading {
                    ProgressView()
                        .tint(.purple)
                }
            }
            
            if viewModel.isTrendsLoading && viewModel.fashionTrends.trends.isEmpty {
                VStack(spacing: 8) {
                    Text("Lade aktuelle Style-Trends...".localized)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                let summary = viewModel.fashionTrends
                let trendColor = (summary.trendColor ?? "Cobaltblau").localized
                let colorHex = summary.trendColorHex ?? "#0047AB"
                
                // Fallback Key Items falls extrahierte leer sind
                let keyItems = summary.extractedKeyItems ?? [
                    ExtractedKeyItem(name: "Leinenkleider".localized, sourceUrl: "https://www.oui.com"),
                    ExtractedKeyItem(name: "Spitzen-Röcke".localized, sourceUrl: "https://www.heuritech.com"),
                    ExtractedKeyItem(name: "Weite Leinenhosen".localized, sourceUrl: "https://www.oui.com")
                ]
                
                VStack(alignment: .leading, spacing: 12) {
                    // 1. Trendfarbe des Monats
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: colorHex))
                                .frame(width: 28, height: 28)
                                .shadow(color: Color(hex: colorHex).opacity(0.4), radius: 6)
                            
                            SketchyCircle(wobble: 1.1, frequency: 3)
                                .stroke(Color.white.opacity(0.3), lineWidth: 1.2)
                                .frame(width: 32, height: 32)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TRENDFARBE DES MONATS".localized)
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundColor(.gray)
                            
                            HStack(spacing: 4) {
                                if let sourceUrlStr = summary.trendColorSourceUrl, let url = URL(string: sourceUrlStr) {
                                    Link(destination: url) {
                                        Text(trendColor)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.purple)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Text(trendColor)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    
                    Divider()
                        .background(Color.white.opacity(0.08))
                    
                    // 2. Must-Have Key Items
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AKTUELLE MUST-HAVES (KEY ITEMS)".localized)
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .padding(.bottom, 2)
                        
                        ForEach(keyItems, id: \.self) { item in
                            keyItemRow(name: item.name, sourceUrl: item.sourceUrl)
                        }
                    }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .purple)
    }
    
    @ViewBuilder
    private func keyItemRow(name: String, sourceUrl: String?) -> some View {
        HStack(spacing: 8) {
            ZStack {
                SketchyCircle(wobble: 1.3, frequency: 4)
                    .stroke(Color.purple.opacity(0.6), lineWidth: 1.0)
                    .frame(width: 14, height: 14)
                Circle()
                    .fill(Color.purple)
                    .frame(width: 6, height: 6)
            }
            
            if let sourceUrlStr = sourceUrl, let url = URL(string: sourceUrlStr) {
                Link(destination: url) {
                    Text(name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.purple)
                }
                .buttonStyle(.plain)
            } else {
                Text(name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
            }
            
            Spacer()
        }
    }
}
