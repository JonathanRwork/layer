import SwiftUI

struct EditClothingView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    let item: ClothingItem
    
    @State private var name: String
    @State private var selectedCategory: ClothingCategory
    @State private var selectedWeather: WeatherSuitability
    
    // Extracted tags & attributes
    @State private var color: String
    @State private var brand: String
    @State private var pattern: String
    @State private var length: String
    
    // Editable tags array
    @State private var tags: [String]
    @State private var newTagText = ""
    
    enum Field {
        case name, newTag, color, brand, pattern, length
    }
    @FocusState private var focusedField: Field?
    
    init(wardrobeViewModel: WardrobeViewModel, item: ClothingItem) {
        self.wardrobeViewModel = wardrobeViewModel
        self.item = item
        _name = State(initialValue: item.name)
        _selectedCategory = State(initialValue: item.category)
        _selectedWeather = State(initialValue: item.weatherType)
        _color = State(initialValue: item.color ?? "")
        _brand = State(initialValue: item.brand ?? "")
        _pattern = State(initialValue: item.pattern ?? "")
        _length = State(initialValue: item.length ?? "")
        _tags = State(initialValue: item.tags)
    }
    
    private func addNewTag() {
        let trimmed = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !tags.contains(trimmed) {
            tags.append(trimmed)
        }
        newTagText = ""
    }
    
    private func categoryIcon(_ cat: ClothingCategory) -> String {
        switch cat {
        case .top: return "tshirt"
        case .bottom: return "figure.walk"
        case .shoes: return "shoeprints.fill"
        case .outerwear: return "snowflake"
        case .accessory: return "sparkles"
        default: return "tag"
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(hex: "08080C")
                    .ignoresSafeArea()
                
                GridOverlayView()
                    .opacity(0.035)
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        
                        // 1. Photo Preview Card (If any)
                        photoPreviewSection
                        
                        // 2. Main Details (Name, Category, Weather)
                        detailsCardSection
                        
                        // 3. Tags Section
                        tagsCardSection
                        
                        // 4. Attributes Section
                        attributesCardSection
                    }
                    .padding()
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Kleidung bearbeiten".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Abbrechen".localized) { dismiss() }
                        .buttonStyle(.premiumScale)
                        .foregroundColor(.white.opacity(0.7))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Speichern".localized) {
                        if !name.isEmpty {
                            wardrobeViewModel.updateClothingItem(
                                id: item.id,
                                name: name,
                                category: selectedCategory,
                                weatherType: selectedWeather,
                                color: color.isEmpty ? nil : color,
                                type: item.type,
                                length: length.isEmpty ? nil : length,
                                brand: brand.isEmpty ? nil : brand,
                                pattern: pattern.isEmpty ? nil : pattern,
                                tags: tags
                            )
                            dismiss()
                        }
                    }
                    .font(.headline.bold())
                    .foregroundColor(name.isEmpty ? .white.opacity(0.3) : .green)
                    .disabled(name.isEmpty)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
    
    // MARK: - Sections
    
    private var photoPreviewSection: some View {
        Group {
            if let imageName = item.imageName, let image = WardrobeStorage.loadImage(named: imageName) {
                VStack(spacing: 12) {
                    SketchedLabel(title: "AKTUELLS FOTO".localized, iconName: "photo.fill", color: .white.opacity(0.5), size: 14)
                    
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 180)
                        .cornerRadius(12)
                        .shadow(radius: 5)
                        .overlay(
                            SketchyRectangle(wobble: 1.2, overshoot: 4)
                                .stroke(item.weatherType.color.opacity(0.7), lineWidth: 1.5)
                        )
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .sketchedCard(padding: 16, accentColor: item.weatherType.color)
            }
        }
    }
    
    private var detailsCardSection: some View {
        VStack(spacing: 16) {
            SketchedLabel(title: "DETAILS & SPEZIFIKATIONEN".localized, iconName: "doc.text.fill", color: .white.opacity(0.5), size: 14)
            
            // Name Field
            VStack(alignment: .leading, spacing: 6) {
                Text("Name des Kleidungsstücks".localized)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
                
                TextField("z.B. Weißes T-Shirt".localized, text: $name)
                    .focused($focusedField, equals: .name)
                    .premiumFocusGlow(isFocused: focusedField == .name, color: .green)
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white.opacity(0.04))
                            SketchyRectangle(wobble: 1.0, overshoot: 3)
                                .stroke(focusedField == .name ? Color.green : Color.white.opacity(0.12), lineWidth: 1.2)
                        }
                    )
            }
            
            // Category Buttons
            VStack(alignment: .leading, spacing: 6) {
                Text("Kategorie".localized)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
                
                HStack(spacing: 6) {
                    ForEach(ClothingCategory.allCases.filter { $0 != .all }, id: \.self) { cat in
                        Button {
                            selectedCategory = cat
                        } label: {
                            VStack(spacing: 6) {
                                SketchedIcon(name: categoryIcon(cat), color: selectedCategory == cat ? .black : .white, size: 18)
                                Text(cat.displayName)
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundColor(selectedCategory == cat ? .black : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                ZStack {
                                    if selectedCategory == cat {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color.white)
                                        SketchyRectangle(wobble: 1.0, overshoot: 3)
                                            .stroke(Color.white, lineWidth: 1.5)
                                    } else {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color.white.opacity(0.06))
                                        SketchyRectangle(wobble: 0.8, overshoot: 2)
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1.0)
                                    }
                                }
                            )
                        }
                        .buttonStyle(.premiumScale)
                    }
                }
            }
            
            // Weather Suitability
            VStack(alignment: .leading, spacing: 6) {
                Text("Wetter-Eignung".localized)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
                
                HStack(spacing: 5) {
                    ForEach(WeatherSuitability.allCases, id: \.self) { weather in
                        Button {
                            selectedWeather = weather
                        } label: {
                            VStack(spacing: 4) {
                                Text(weather.emoji)
                                    .font(.system(size: 16))
                                Text(weather.displayName.replacingOccurrences(of: " (< ", with: "\n<").replacingOccurrences(of: " (", with: "\n").replacingOccurrences(of: ")", with: ""))
                                    .font(.system(size: 8, weight: .bold))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .foregroundColor(selectedWeather == weather ? .black : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                ZStack {
                                    if selectedWeather == weather {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(weather.color)
                                        SketchyRectangle(wobble: 1.0, overshoot: 3)
                                            .stroke(weather.color, lineWidth: 1.5)
                                    } else {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color.white.opacity(0.06))
                                        SketchyRectangle(wobble: 0.8, overshoot: 2)
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1.0)
                                    }
                                }
                            )
                        }
                        .buttonStyle(.premiumScale)
                    }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .green)
    }
    
    private var tagsCardSection: some View {
        VStack(spacing: 12) {
            SketchedLabel(title: "SCHLAGWORTE & SCHLÜSSELWÖRTER (TAGS)".localized, iconName: "sparkles", color: .white.opacity(0.5), size: 14)
            
            if tags.isEmpty {
                Text("Keine Tags erfasst.".localized)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tags.indices, id: \.self) { index in
                            HStack(spacing: 4) {
                                Text(tags[index])
                                    .font(.system(size: 11, weight: .bold))
                                
                                Button {
                                    tags.remove(at: index)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 12))
                                }
                                .foregroundColor(.white.opacity(0.6))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(8)
                            .overlay(
                                SketchyRectangle(wobble: 0.8, overshoot: 2)
                                    .stroke(Color.white.opacity(0.18), lineWidth: 1.0)
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            // Add tag row
            HStack {
                TextField("Neuen Tag hinzufügen...".localized, text: $newTagText, onCommit: {
                    addNewTag()
                })
                .focused($focusedField, equals: .newTag)
                .premiumFocusGlow(isFocused: focusedField == .newTag, color: .green)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.04))
                        SketchyRectangle(wobble: 1.0, overshoot: 3)
                            .stroke(focusedField == .newTag ? Color.green : Color.white.opacity(0.12), lineWidth: 1.0)
                    }
                )
                
                if !newTagText.isEmpty {
                    Button {
                        addNewTag()
                    } label: {
                        Text("Hinzufügen".localized)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.green)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.green.opacity(0.15))
                            .cornerRadius(10)
                    }
                    .buttonStyle(.premiumScale)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .purple)
    }
    
    private var attributesCardSection: some View {
        VStack(spacing: 12) {
            SketchedLabel(title: "ATTRIBUTE BEARBEITEN".localized, iconName: "slider.horizontal.3", color: .white.opacity(0.5), size: 14)
            
            VStack(spacing: 10) {
                attributeEditRow(label: "Farbe".localized, text: $color, icon: "paintpalette", field: .color)
                attributeEditRow(label: "Marke".localized, text: $brand, icon: "tag", field: .brand)
                attributeEditRow(label: "Muster".localized, text: $pattern, icon: "doc.plaintext", field: .pattern)
                attributeEditRow(label: "Stil / Länge".localized, text: $length, icon: "ruler", field: .length)
            }
        }
        .sketchedCard(padding: 16, accentColor: .yellow)
    }
    
    private func attributeEditRow(label: String, text: Binding<String>, icon: String, field: Field) -> some View {
        HStack {
            SketchedIcon(name: icon, color: .white.opacity(0.5), size: 14)
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.6))
            
            Spacer()
            
            TextField("z.B. Nike".localized, text: text)
                .focused($focusedField, equals: field)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.blue)
                .multilineTextAlignment(.trailing)
                .frame(width: 140)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.03))
                        if focusedField == field {
                            SketchyRectangle(wobble: 0.8, overshoot: 2)
                                .stroke(Color.blue, lineWidth: 1.0)
                        }
                    }
                )
        }
    }
}
