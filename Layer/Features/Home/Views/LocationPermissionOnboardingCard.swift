import SwiftUI

struct LocationPermissionOnboardingCard: View {
    @ObservedObject var viewModel: WeatherViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                SketchedIcon(name: "location.circle.fill", color: .cyan, size: 36)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Standort freigeben".localized)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Für passgenaue Empfehlungen".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            
            Text("Layer benötigt deinen Standort, um dir das aktuelle Wetter an deinem Ort anzuzeigen und die optimalen Outfits aus deinem Kleiderschrank zu empfehlen.".localized)
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            
            Button {
                HapticHelper.triggerMedium()
                viewModel.requestLocationPermission()
            } label: {
                HStack {
                    Spacer()
                    Text("Standortzugriff erlauben".localized)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                    Spacer()
                }
                .padding(.vertical, 10)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.cyan.opacity(0.12))
                        SketchyRectangle(wobble: 1.0, overshoot: 4)
                            .stroke(Color.cyan, lineWidth: 1.2)
                    }
                )
            }
            .buttonStyle(.premiumScale)
        }
        .sketchedCard(padding: 16, accentColor: .cyan)
    }
}
