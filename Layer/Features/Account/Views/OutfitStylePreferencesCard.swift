import SwiftUI

struct OutfitStylePreferencesCard: View {
    @Binding var outfitStylePreference: String
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SketchedLabel(title: "OUTFIT-STILPRÄFERENZ".localized, iconName: "jacket", color: .cyan, size: 14, font: .system(size: 10, weight: .bold))
            
            HStack(spacing: 6) {
                ForEach(["Slim-Fit", "Regular", "Baggy", "Oversized"], id: \.self) { style in
                    Button {
                        hapticFeedback(.light)
                        outfitStylePreference = style
                    } label: {
                        Text(style)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(outfitStylePreference == style ? .cyan : .white.opacity(0.6))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(outfitStylePreference == style ? Color.cyan.opacity(0.15) : Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(outfitStylePreference == style ? Color.cyan.opacity(0.4) : Color.clear, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.premiumScale)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .cyan)
    }
}
