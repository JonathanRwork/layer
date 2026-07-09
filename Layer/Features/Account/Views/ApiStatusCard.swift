import SwiftUI

struct ApiStatusCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SketchedLabel(title: "SYSTEMSTATUS & KI-KONFIGURATION".localized, iconName: "cpu", color: .white.opacity(0.5), size: 14, font: .system(size: 10, weight: .bold))
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gemini AI (Garderobe)")
                        .font(.system(size: 15, weight: .bold))
                    Text("Modell: ".localized + AIModelConfig.Gemini.visionModel)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                    Text("Aktiviert".localized)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.1))
                .cornerRadius(10)
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gemini AI (Outfit-Empfehlung)")
                        .font(.system(size: 15, weight: .bold))
                    Text("Modell: ".localized + AIModelConfig.Gemini.outfitModel)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                    Text("Aktiviert".localized)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.1))
                .cornerRadius(10)
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Hintergrundentfernung".localized)
                        .font(.system(size: 15, weight: .bold))
                    Text("Lokales Apple Core Image".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                Text("Bereit".localized)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(10)
            }
        }
        .sketchedCard(padding: 16, accentColor: .orange)
    }
}
