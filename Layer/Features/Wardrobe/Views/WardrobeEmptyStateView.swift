import SwiftUI

struct WardrobeEmptyStateView: View {
    @Binding var searchQuery: String
    @Binding var selectedCategory: ClothingCategory
    var onAddRequested: () -> Void
    var hasItemsAtAll: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            SketchedIcon(name: hasItemsAtAll ? "magnifyingglass" : "hanger", color: .white.opacity(0.4), size: 60)
            Text(hasItemsAtAll ? "Keine Kleidungsstücke gefunden".localized : "Dein Kleiderschrank ist leer".localized)
                .font(.headline)
                .foregroundColor(.white.opacity(0.8))
            Text(hasItemsAtAll ? "Passe deine Suche an oder füge ein neues Kleidungsstück hinzu.".localized : "Füge dein erstes Kleidungsstück hinzu, um deinen digitalen Kleiderschrank zu füllen.".localized)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            if hasItemsAtAll {
                Button("Suche zurücksetzen".localized) {
                    searchQuery = ""
                    selectedCategory = .all
                }
                .font(.subheadline.bold())
                .foregroundColor(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.top, 10)
            } else {
                Button("Kleidung hinzufügen".localized) {
                    onAddRequested()
                }
                .font(.subheadline.bold())
                .foregroundColor(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.green)
                .clipShape(Capsule())
                .padding(.top, 10)
            }
        }
        .sketchedCard(padding: 24, accentColor: .white, hasBackground: false)
        .padding()
    }
}
