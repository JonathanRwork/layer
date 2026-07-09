import SwiftUI

struct WardrobeStatsCardView: View {
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    
    private func categoryStatRow(title: String, count: Int, color: Color) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.7))
            
            Text("\(count)")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 20, alignment: .trailing)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SketchedLabel(title: "DEIN SCHRANK IM ÜBERBLICK".localized, iconName: "hanger", color: .purple, size: 14, font: .system(size: 10, weight: .bold))
            
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(wardrobeViewModel.clothingItems.count)")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Kleidungsstücke".localized)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                // Horizontal breakdown pills
                VStack(alignment: .trailing, spacing: 6) {
                    categoryStatRow(title: "Oberteile".localized, count: wardrobeViewModel.clothingItems.filter { $0.category == .top }.count, color: .blue)
                    categoryStatRow(title: "Unterteile".localized, count: wardrobeViewModel.clothingItems.filter { $0.category == .bottom }.count, color: .green)
                    categoryStatRow(title: "Jacken".localized, count: wardrobeViewModel.clothingItems.filter { $0.category == .outerwear }.count, color: .orange)
                    categoryStatRow(title: "Schuhe".localized, count: wardrobeViewModel.clothingItems.filter { $0.category == .shoes }.count, color: .purple)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .purple)
    }
}
