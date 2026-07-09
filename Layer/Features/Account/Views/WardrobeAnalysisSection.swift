import SwiftUI

struct WardrobeAnalysisSection: View {
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    
    private var weatherSuitabilityStats: (hot: Int, mild: Int, cold: Int, freezing: Int, rainy: Int) {
        var hot = 0, mild = 0, cold = 0, freezing = 0, rainy = 0
        for item in wardrobeViewModel.clothingItems {
            switch item.weatherType {
            case .hot: hot += 1
            case .mild: mild += 1
            case .cold: cold += 1
            case .freezing: freezing += 1
            case .rainy: rainy += 1
            }
        }
        return (hot, mild, cold, freezing, rainy)
    }
    
    private var detectedPatternsStats: (plain: Int, dotted: Int, checkered: Int, striped: Int, other: Int, total: Int) {
        var plain = 0, dotted = 0, checkered = 0, striped = 0, other = 0
        let items = wardrobeViewModel.clothingItems
        for item in items {
            guard let pattern = item.pattern?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines), !pattern.isEmpty else {
                plain += 1
                continue
            }
            
            if pattern.contains("einfarbig") || pattern.contains("ohne") || pattern.contains("kein") || pattern.contains("uni") {
                plain += 1
            } else if pattern.contains("gepunktet") || pattern.contains("punkte") || pattern.contains("punkt") {
                dotted += 1
            } else if pattern.contains("kariert") || pattern.contains("karo") || pattern.contains("checkered") {
                checkered += 1
            } else if pattern.contains("gestreift") || pattern.contains("streifen") || pattern.contains("striped") {
                striped += 1
            } else {
                other += 1
            }
        }
        return (plain, dotted, checkered, striped, other, items.count)
    }
    
    private var colorPaletteStats: [(colorName: String, count: Int)] {
        var counts: [String: Int] = [:]
        for item in wardrobeViewModel.clothingItems {
            if let color = item.color, !color.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let capitalized = color.capitalized
                counts[capitalized, default: 0] += 1
            }
        }
        return counts.map { ($0.key, $0.value) }.sorted { $0.count > $1.count }
    }
    
    private func colorFromName(_ name: String) -> Color {
        let n = name.lowercased()
        if n.contains("schwarz") { return .black }
        if n.contains("weiß") || n.contains("weiss") { return .white }
        if n.contains("blau") { return .blue }
        if n.contains("rot") { return .red }
        if n.contains("grün") || n.contains("gruen") { return .green }
        if n.contains("gelb") { return .yellow }
        if n.contains("grau") { return .gray }
        if n.contains("orange") { return .orange }
        if n.contains("rosa") || n.contains("pink") { return .pink }
        if n.contains("braun") { return .brown }
        if n.contains("lila") || n.contains("violett") { return .purple }
        return .secondary
    }
    
    private func suitabilityPill(emoji: String, count: Int, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            SketchedIcon(name: emoji, color: color, size: 24)
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
            Text("\(count)")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.04))
        .cornerRadius(12)
    }
    
    private func patternRow(name: String, count: Int, total: Int, icon: String) -> some View {
        HStack(spacing: 12) {
            SketchedIcon(name: icon, color: .blue, size: 14)
                .frame(width: 20)
            
            Text(name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.8))
            
            Spacer()
            
            Text("\(count)")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
            
            let percentage = total > 0 ? Double(count) / Double(total) : 0.0
            
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 80, height: 6)
                
                Capsule()
                    .fill(Color.blue)
                    .frame(width: CGFloat(percentage * 80), height: 6)
            }
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SketchedLabel(title: "ERWEITERTE ANALYSE DEINER GARDEROBE".localized, iconName: "chart.bar.xaxis", color: .white.opacity(0.5), size: 14, font: .system(size: 10, weight: .bold))
            
            // 1. Weather suitability stats
            VStack(alignment: .leading, spacing: 10) {
                Text("Wetter-Eignung".localized)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
                
                let stats = weatherSuitabilityStats
                HStack(spacing: 8) {
                    suitabilityPill(emoji: "☀️", count: stats.hot, label: "Heiß".localized, color: .orange)
                    suitabilityPill(emoji: "🌤️", count: stats.mild, label: "Mild".localized, color: .green)
                    suitabilityPill(emoji: "🧣", count: stats.cold, label: "Kalt".localized, color: .blue)
                    suitabilityPill(emoji: "❄️", count: stats.freezing, label: "Eisig".localized, color: .cyan)
                    suitabilityPill(emoji: "☔", count: stats.rainy, label: "Regen".localized, color: .purple)
                }
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // 2. Pattern detection analytics
            VStack(alignment: .leading, spacing: 10) {
                Text("Muster & Texturen".localized)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
                
                let patterns = detectedPatternsStats
                
                if wardrobeViewModel.clothingItems.isEmpty {
                    Text("Scanne Kleidungsstücke, um Musteranalysen anzuzeigen.".localized)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                } else {
                    VStack(spacing: 8) {
                        patternRow(name: "Einfarbig".localized, count: patterns.plain, total: patterns.total, icon: "square.fill")
                        patternRow(name: "Gepunktet".localized, count: patterns.dotted, total: patterns.total, icon: "circle.dotted")
                        patternRow(name: "Karriert".localized, count: patterns.checkered, total: patterns.total, icon: "squareshape.split.2x2")
                        patternRow(name: "Gestreift".localized, count: patterns.striped, total: patterns.total, icon: "line.3.horizontal")
                        patternRow(name: "Andere".localized, count: patterns.other, total: patterns.total, icon: "questionmark.square.dashed")
                    }
                }
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // 3. Color palette analysis
            VStack(alignment: .leading, spacing: 10) {
                Text("Deine Farbpalette".localized)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
                
                let colors = colorPaletteStats
                if colors.isEmpty {
                    Text("Keine Farben erfasst.".localized)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(colors, id: \.colorName) { c in
                                VStack(spacing: 6) {
                                    Circle()
                                        .fill(colorFromName(c.colorName))
                                        .frame(width: 32, height: 32)
                                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                                    
                                    Text(c.colorName.localized)
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.7))
                                    
                                    Text("\(c.count)")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .frame(width: 60)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                            }
                        }
                    }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .blue)
    }
}
