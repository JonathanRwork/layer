import SwiftUI

struct PollenCardView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @Binding var selectedDetail: DetailType?
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        Button {
            hapticFeedback(.light)
            selectedDetail = .pollen
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                SketchedLabel(title: "POLLEN".localized, iconName: "leaf.fill", color: .green, size: 14, font: .system(size: 10, weight: .bold))
                
                let activePollen = viewModel.pollenResults.filter { $0.value > 0 }
                if activePollen.isEmpty {
                    Text("Keine".localized)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    ForEach(activePollen.prefix(3), id: \.name) { pollen in
                        HStack {
                            Text(pollen.name)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer()
                            Text(pollen.levelDescription)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(pollen.color)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 1)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .sketchedCard(padding: 16, accentColor: .green)
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Pollenbelastung ansehen")
    }
}
