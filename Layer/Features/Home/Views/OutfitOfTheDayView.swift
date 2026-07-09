import SwiftUI

struct OutfitOfTheDayView: View {
    @ObservedObject var viewModel: WeatherViewModel
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    @Binding var selectedTab: Int
    
    @State private var isSparkleBreathing = false
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    private func findWardrobeItem(named name: String, category: ClothingCategory) -> ClothingItem? {
        let items = wardrobeViewModel.clothingItems
        let cleanName = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if let exact = items.first(where: { $0.name.lowercased() == cleanName }) {
            return exact
        }
        if let contains = items.first(where: { cleanName.contains($0.name.lowercased()) || $0.name.lowercased().contains(cleanName) }) {
            return contains
        }
        return items.first(where: { $0.category == category })
    }
    
    @ViewBuilder
    private func outfitItemTile(categoryName: String, itemName: String, item: ClothingItem?, fallbackIcon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(categoryName)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.5))
            
            ZStack {
                if let matched = item, let imageName = matched.imageName, let uiImage = WardrobeStorage.loadImage(named: imageName) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 85, height: 85)
                        .cornerRadius(12)
                        .clipped()
                } else {
                    VStack(spacing: 4) {
                        SketchedIcon(name: item?.icon ?? fallbackIcon, color: .white.opacity(0.7), size: 28)
                    }
                    .frame(width: 85, height: 85)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(12)
                }
                
                // Tag badge
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text(item != nil ? "Schrank".localized : "Vorschlag".localized)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(item != nil ? Color.blue.opacity(0.8) : Color.white.opacity(0.2))
                            .cornerRadius(6)
                    }
                    .padding(4)
                }
            }
            .frame(width: 85, height: 85)
            
            Text(itemName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(width: 85, alignment: .leading)
        }
        .padding(10)
        .background(
            ZStack {
                Rectangle().fill(Color.white.opacity(0.04))
                SketchyRectangle(wobble: 1.0, overshoot: 4)
                    .stroke(Color.white.sketchTinted().opacity(0.18), lineWidth: 1.0)
            }
        )
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SketchedLabel(title: "DEIN KI-OUTFIT FÜR HEUTE".localized, iconName: "brain", color: .cyan, size: 14, font: .system(size: 11, weight: .bold))
                Spacer()
                if viewModel.isAIClothingLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.cyan)
                } else {
                    Button {
                        hapticFeedback(.medium)
                        viewModel.generateAIClothingAdvice(wardrobeItems: wardrobeViewModel.clothingItems, force: true)
                    } label: {
                        Text("Aktualisieren".localized)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.cyan)
                    }
                }
            }
            
            if viewModel.isAIClothingLoading {
                VStack(spacing: 8) {
                    Text("Dein Kleiderschrank wird durchsucht...".localized)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                    Text("KI generiert das perfekte Outfit basierend auf deinen Temperatureinstellungen...".localized)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .shimmering()
            } else if let aiAdvice = viewModel.aiClothingAdvice {
                Text(aiAdvice.summary)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.bottom, 2)
                
                // Trend-Hinweis anzeigen
                if let trendNote = aiAdvice.trendNote, !trendNote.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        SketchedIcon(name: "sparkles", color: .purple, size: 14)
                            .rotationEffect(.degrees(isSparkleBreathing ? 5 : -5))
                            .scaleEffect(isSparkleBreathing ? 1.05 : 0.95)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                                    isSparkleBreathing = true
                                }
                            }
                        Text(trendNote)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.purple.opacity(0.9))
                            .multilineTextAlignment(.leading)
                    }
                    .padding(8)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(10)
                    .padding(.bottom, 4)
                }
                
                // Outfit Items Carousel or Grid
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        outfitItemTile(
                            categoryName: "Oberteil".localized,
                            itemName: aiAdvice.top,
                            item: findWardrobeItem(named: aiAdvice.top, category: .top),
                            fallbackIcon: "tshirt"
                        )
                        
                        outfitItemTile(
                            categoryName: "Unterteil".localized,
                            itemName: aiAdvice.bottom,
                            item: findWardrobeItem(named: aiAdvice.bottom, category: .bottom),
                            fallbackIcon: "figure.walk"
                        )
                        
                        if let outerwear = aiAdvice.outerwear {
                            outfitItemTile(
                                categoryName: "Jacke".localized,
                                itemName: outerwear,
                                item: findWardrobeItem(named: outerwear, category: .outerwear),
                                fallbackIcon: "snowflake"
                            )
                        }
                        
                        outfitItemTile(
                            categoryName: "Schuhe".localized,
                            itemName: aiAdvice.shoes,
                            item: findWardrobeItem(named: aiAdvice.shoes, category: .shoes),
                            fallbackIcon: "shoeprints.fill"
                        )
                        
                        if let accessory = aiAdvice.accessory {
                            outfitItemTile(
                                categoryName: "Zubehör".localized,
                                itemName: accessory,
                                item: findWardrobeItem(named: accessory, category: .accessory),
                                fallbackIcon: "sparkles"
                            )
                        }
                    }
                }
            } else if let errorMsg = viewModel.aiClothingError {
                // Show error + fallback to rules-based advice
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 13))
                    Text(errorMsg)
                        .font(.system(size: 12))
                        .foregroundColor(.yellow.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }
                .padding(10)
                .background(Color.yellow.opacity(0.1))
                .cornerRadius(10)
                .padding(.bottom, 6)
                
                // Still show rules-based fallback
                Text(viewModel.clothingAdvice.summary)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.bottom, 6)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        outfitItemTile(
                            categoryName: "Oberteil".localized,
                            itemName: viewModel.clothingAdvice.top,
                            item: viewModel.clothingAdvice.topItem,
                            fallbackIcon: "tshirt"
                        )
                        
                        outfitItemTile(
                            categoryName: "Unterteil".localized,
                            itemName: viewModel.clothingAdvice.bottom,
                            item: viewModel.clothingAdvice.bottomItem,
                            fallbackIcon: "figure.walk"
                        )
                        
                        if let outerwear = viewModel.clothingAdvice.outerwear {
                            outfitItemTile(
                                categoryName: "Jacke".localized,
                                itemName: outerwear,
                                item: viewModel.clothingAdvice.outerwearItem,
                                fallbackIcon: "snowflake"
                            )
                        }
                        
                        outfitItemTile(
                            categoryName: "Schuhe".localized,
                            itemName: viewModel.clothingAdvice.shoes,
                            item: viewModel.clothingAdvice.shoesItem,
                            fallbackIcon: "shoeprints.fill"
                        )
                        
                        if let accessory = viewModel.clothingAdvice.accessory {
                            outfitItemTile(
                                categoryName: "Zubehör".localized,
                                itemName: accessory,
                                item: viewModel.clothingAdvice.accessoryItem,
                                fallbackIcon: "sparkles"
                            )
                        }
                    }
                }
            } else {
                // Kein Fehler, aber noch keine KI-Empfehlung → Regelbasierter Fallback
                Text(viewModel.clothingAdvice.summary)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.bottom, 6)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        outfitItemTile(
                            categoryName: "Oberteil".localized,
                            itemName: viewModel.clothingAdvice.top,
                            item: viewModel.clothingAdvice.topItem,
                            fallbackIcon: "tshirt"
                        )
                        outfitItemTile(
                            categoryName: "Unterteil".localized,
                            itemName: viewModel.clothingAdvice.bottom,
                            item: viewModel.clothingAdvice.bottomItem,
                            fallbackIcon: "figure.walk"
                        )
                        if let outerwear = viewModel.clothingAdvice.outerwear {
                            outfitItemTile(
                                categoryName: "Jacke".localized,
                                itemName: outerwear,
                                item: viewModel.clothingAdvice.outerwearItem,
                                fallbackIcon: "snowflake"
                            )
                        }
                        outfitItemTile(
                            categoryName: "Schuhe".localized,
                            itemName: viewModel.clothingAdvice.shoes,
                            item: viewModel.clothingAdvice.shoesItem,
                            fallbackIcon: "shoeprints.fill"
                        )
                        if let accessory = viewModel.clothingAdvice.accessory {
                            outfitItemTile(
                                categoryName: "Zubehör".localized,
                                itemName: accessory,
                                item: viewModel.clothingAdvice.accessoryItem,
                                fallbackIcon: "sparkles"
                            )
                        }
                    }
                }
            }
            
            Button {
                hapticFeedback(.light)
                selectedTab = 2 // Go to Garderobe
            } label: {
                HStack {
                    SketchedIcon(name: "hanger", color: .white, size: 16)
                    Text("Kleiderschrank verwalten".localized)
                        .font(.system(size: 14, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.1))
                .cornerRadius(16)
                .foregroundColor(.white)
            }
            .padding(.top, 4)
        }
        .sketchedCard(padding: 16, accentColor: .white)
        .onChange(of: viewModel.isAIClothingLoading) { oldValue, newValue in
            if !newValue {
                if viewModel.aiClothingAdvice != nil {
                    HapticHelper.triggerSuccess()
                } else if viewModel.aiClothingError != nil {
                    HapticHelper.triggerWarning()
                }
            }
        }
    }
}
