import SwiftUI

struct DetailedClothingCard: View {
    let item: ClothingItem
    @Binding var editingItem: ClothingItem?
    @Binding var itemToDelete: ClothingItem?
    
    private func attributeRow(label: String, value: String, systemImage: String) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                SketchedIcon(name: systemImage, color: .white.opacity(0.5), size: 14)
                    .frame(width: 16)
                
                Text(label)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
                    .layoutPriority(1)
                
                Spacer()
                
                Text(value)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .truncationMode(.tail)
            }
            Divider().background(.white.opacity(0.08))
        }
    }
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // Image section (Larger format)
                ZStack {
                    if let imageName = item.imageName, let image = WardrobeStorage.loadImage(named: imageName) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 240)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 4)
                            .overlay(
                                SketchyRectangle(wobble: 1.2, overshoot: 5)
                                    .stroke(item.weatherType.color.opacity(0.7), lineWidth: 1.8)
                            )
                            .padding(.top, 10)
                    } else {
                        VStack(spacing: 12) {
                            SketchedIcon(name: item.icon, color: item.weatherType.color.opacity(0.8), size: 100)
                            
                            Text(item.category.displayName)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .frame(height: 240)
                        .frame(maxWidth: .infinity)
                        .background(Color.clear)
                        .cornerRadius(16)
                        .overlay(
                            SketchyRectangle(wobble: 1.5, overshoot: 5)
                                .stroke(item.weatherType.color.opacity(0.4), lineWidth: 1.5)
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                
                // Description & Title Section
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        Text(item.name)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Spacer()
                        
                        SketchedIcon(name: item.weatherType.emoji, color: item.weatherType.color, size: 24)
                            .padding(8)
                            .background(
                                SketchyCircle(wobble: 1.0, frequency: 3)
                                    .stroke(item.weatherType.color.opacity(0.3), lineWidth: 1.0)
                            )
                    }
                    
                    // Attributes Vertical Stack
                    VStack(spacing: 8) {
                        attributeRow(label: "Kategorie".localized, value: item.category.displayName, systemImage: item.icon)
                        attributeRow(label: "Wetter-Eignung".localized, value: "\(item.weatherType.emoji) \(item.weatherType.displayName)", systemImage: "cloud.sun.fill")
                        if let color = item.color, !color.isEmpty {
                            attributeRow(label: "Farbe".localized, value: color.localized, systemImage: "paintpalette.fill")
                        }
                        if let brand = item.brand, !brand.isEmpty {
                            attributeRow(label: "Marke".localized, value: brand, systemImage: "tag.fill")
                        }
                        if let pattern = item.pattern, !pattern.isEmpty {
                            attributeRow(label: "Muster".localized, value: pattern.localized, systemImage: "doc.plaintext.fill")
                        }
                        if let length = item.length, !length.isEmpty {
                            attributeRow(label: "Stil / Länge".localized, value: length, systemImage: "ruler.fill")
                        }
                    }
                    
                    // Tags
                    if !item.tags.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tags".localized)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white.opacity(0.5))
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(item.tags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.clear)
                                            .cornerRadius(6)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(Color.white.opacity(0.15), lineWidth: 0.8)
                                            )
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 4)
                
                // Options Button (3-dots context menu)
                HStack {
                    Spacer()
                    Menu {
                        Button {
                            editingItem = item
                        } label: {
                            Label("Bearbeiten".localized, systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            itemToDelete = item
                        } label: {
                            Label("Löschen".localized, systemImage: "trash")
                        }
                    } label: {
                        HStack(spacing: 6) {
                            SketchedIcon(name: "ellipsis", color: .white.opacity(0.8), size: 16)
                        }
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.clear)
                        .cornerRadius(10)
                        .overlay(
                            SketchyRectangle(wobble: 0.8, overshoot: 2)
                                .stroke(Color.white.opacity(0.25), lineWidth: 1.0)
                        )
                    }
                    .buttonStyle(.premiumScale)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .sketchedCard(padding: 20, accentColor: item.weatherType.color, hasBackground: false)
    }
}
