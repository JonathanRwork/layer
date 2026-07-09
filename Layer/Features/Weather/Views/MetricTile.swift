import SwiftUI

struct MetricTile: View {
    let title: String
    let value: String
    var unit: String = ""
    let subtitle: String
    let icon: String
    var action: () -> Void = {}
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SketchedLabel(title: title, iconName: icon, color: .white.opacity(0.5), size: 14, font: .system(size: 10, weight: .bold))
                }
                HStack(alignment: .lastTextBaseline, spacing: 2) {
                    Text(value).font(.system(size: 28, weight: .medium))
                    Text(unit).font(.headline).foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                Text(subtitle).font(.system(size: 12)).foregroundColor(.white.opacity(0.9)).lineLimit(1)
            }
            .frame(height: 118)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sketchedCard(padding: 12, accentColor: .cyan)
        }
        .buttonStyle(.plain)
    }
}
