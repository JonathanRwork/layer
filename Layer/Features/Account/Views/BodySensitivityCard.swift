import SwiftUI

struct BodySensitivityCard: View {
    @Binding var showingBodySensitivitySheet: Bool
    let headSensitivity: TemperatureSensitivity
    let armsSensitivity: TemperatureSensitivity
    let torsoSensitivity: TemperatureSensitivity
    let pelvisSensitivity: TemperatureSensitivity
    let legsSensitivity: TemperatureSensitivity
    let feetSensitivity: TemperatureSensitivity
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    var body: some View {
        Button {
            hapticFeedback(.light)
            showingBodySensitivitySheet = true
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                SketchedLabel(title: "KÖRPER-TEMPERATUREMPFINDLICHKEIT".localized, iconName: "figure.walk", color: .white.opacity(0.5), size: 14, font: .system(size: 10, weight: .bold))
                
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.3), lineWidth: 1.2)
                            .frame(width: 12, height: 12)
                            .position(x: 20, y: 14)
                        
                        Path { path in
                            path.move(to: CGPoint(x: 20, y: 20))
                            path.addLine(to: CGPoint(x: 20, y: 38))
                            path.move(to: CGPoint(x: 10, y: 24))
                            path.addLine(to: CGPoint(x: 30, y: 24))
                            path.move(to: CGPoint(x: 20, y: 38))
                            path.addLine(to: CGPoint(x: 14, y: 53))
                            path.move(to: CGPoint(x: 20, y: 38))
                            path.addLine(to: CGPoint(x: 26, y: 53))
                        }
                        .stroke(Color.white.opacity(0.3), lineWidth: 1.5)
                    }
                    .frame(width: 40, height: 60)
                    .background(Color.white.opacity(0.03))
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Kälte- & Wärme-Zonen".localized)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                        
                        let coldCount = [headSensitivity, armsSensitivity, torsoSensitivity, pelvisSensitivity, legsSensitivity, feetSensitivity].filter { $0 == .cold }.count
                        let warmCount = [headSensitivity, armsSensitivity, torsoSensitivity, pelvisSensitivity, legsSensitivity, feetSensitivity].filter { $0 == .warm }.count
                        
                        if coldCount == 0 && warmCount == 0 {
                            Text("Standard-Temperaturempfindlichkeit aktiv.".localized)
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        } else {
                            let coldLabel = coldCount == 1 ? "Kältezone".localized : "Kältezonen".localized
                            let warmLabel = warmCount == 1 ? "Wärmezone".localized : "Wärmezonen".localized
                            Text("\(coldCount) \(coldLabel) (\(headSensitivity.emoji)), \(warmCount) \(warmLabel) (\(torsoSensitivity.emoji))")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sketchedCard(padding: 16, accentColor: .yellow)
    }
}
