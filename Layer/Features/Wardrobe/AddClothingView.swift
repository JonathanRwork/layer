import SwiftUI
import PhotosUI

struct AddClothingView: View {
    var geminiService: GeminiServiceProtocol = GeminiService()
    @Environment(\.dismiss) var dismiss
    @ObservedObject var wardrobeViewModel: WardrobeViewModel
    
    @State private var name = ""
    @State private var selectedCategory: ClothingCategory = .top
    @State private var selectedWeather: WeatherSuitability = .mild
    
    // Photo Selection State
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var inputImage: UIImage? = nil
    @State private var isProcessingAndAnalyzing = false
    @State private var isShowingCamera = false
    @State private var isShowingCameraAlert = false
    
    // AI analysis State
    @State private var apiError: String? = nil
    @State private var streamingText = ""
    
    // Extracted tags
    @State private var detectedColor = ""
    @State private var detectedBrand = ""
    @State private var detectedLength = ""
    @State private var detectedType = ""
    @State private var detectedPattern = ""
    
    // Editable tags array
    @State private var tags: [String] = []
    @State private var newTagText = ""
    
    enum Field {
        case name, newTag, color, brand, pattern, length
    }
    @FocusState private var focusedField: Field?
    
    private func addNewTag() {
        let trimmed = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !tags.contains(trimmed) {
            tags.append(trimmed)
        }
        newTagText = ""
    }
    
    private func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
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
                        // 1. Photo Selection & Preview Card
                        photoCardSection
                        
                        // 2. Main Details (Name, Category, Weather)
                        detailsCardSection
                        
                        // 3. AI Logs & Errors
                        aiStatusCardSection
                        
                        // 4. Tags & Custom attributes
                        if !tags.isEmpty || inputImage != nil {
                            tagsCardSection
                            attributesCardSection
                        }
                    }
                    .padding()
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Kleidung hinzufügen".localized)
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
                            HapticHelper.triggerSuccess()
                            wardrobeViewModel.addClothingItem(
                                name: name,
                                category: selectedCategory,
                                weatherType: selectedWeather,
                                image: inputImage,
                                color: detectedColor.isEmpty ? nil : detectedColor,
                                type: detectedType.isEmpty ? nil : detectedType,
                                length: detectedLength.isEmpty ? nil : detectedLength,
                                brand: detectedBrand.isEmpty ? nil : detectedBrand,
                                pattern: detectedPattern.isEmpty ? nil : detectedPattern,
                                tags: tags
                            )
                            dismiss()
                        }
                    }
                    .font(.headline.bold())
                    .foregroundColor(name.isEmpty || isProcessingAndAnalyzing ? .white.opacity(0.3) : .green)
                    .buttonStyle(.premiumScale)
                    .disabled(name.isEmpty || isProcessingAndAnalyzing)
                }
            }
            .preferredColorScheme(.dark)
            .sheet(isPresented: $isShowingCamera) {
                CameraImagePicker(onImagePicked: { img in
                    processCapturedImage(img)
                })
            }
            .alert("Kamera nicht verfügbar".localized, isPresented: $isShowingCameraAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Die Kamera kann auf diesem Gerät (oder Simulator) nicht geöffnet werden.".localized)
            }
        }
    }
    
    // MARK: - Sections
    
    private var photoCardSection: some View {
        VStack(spacing: 12) {
            SketchedLabel(title: "BILD AUSWÄHLEN (HINTERGRUND ENTFERNEN & KI-TAGGING)".localized, iconName: "camera.fill", color: .white.opacity(0.5), size: 14)
            
            if isProcessingAndAnalyzing {
                VStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 140, height: 140)
                        .shimmering()
                        .overlay(
                            SketchyRectangle(wobble: 1.5, overshoot: 4)
                                .stroke(Color.blue.opacity(0.4), lineWidth: 1.5)
                        )
                    
                    Text("Entferne Hintergrund und analysiere Kleidungsstück...".localized)
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                        .multilineTextAlignment(.center)
                        .shimmering()
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            } else {
                if let image = inputImage {
                    VStack(spacing: 14) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                            .cornerRadius(12)
                            .shadow(radius: 5)
                            .overlay(
                                SketchyRectangle(wobble: 1.2, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.7), lineWidth: 1.5)
                            )
                        
                        HStack(spacing: 12) {
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack(spacing: 6) {
                                    SketchedIcon(name: "photo.on.rectangle", color: .blue, size: 14)
                                    Text("Aus Galerie".localized)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.blue)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(10)
                                .overlay(
                                    SketchyRectangle(wobble: 0.8, overshoot: 2)
                                        .stroke(Color.blue.opacity(0.4), lineWidth: 1.0)
                                )
                            }
                            .buttonStyle(.plain)
                            
                            Button {
                                hapticFeedback(.light)
                                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    isShowingCamera = true
                                } else {
                                    isShowingCameraAlert = true
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    SketchedIcon(name: "camera", color: .blue, size: 14)
                                    Text("Neu aufnehmen".localized)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.blue)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.04))
                                .cornerRadius(10)
                                .overlay(
                                    SketchyRectangle(wobble: 0.8, overshoot: 2)
                                        .stroke(Color.blue.opacity(0.4), lineWidth: 1.0)
                                )
                            }
                            .buttonStyle(.premiumScale)
                        }
                    }
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                } else {
                    HStack(spacing: 14) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            VStack(spacing: 12) {
                                SketchedIcon(name: "photo.badge.plus", color: .blue, size: 32)
                                Text("Galerie importieren".localized)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.blue)
                            }
                            .padding(.vertical, 24)
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(12)
                            .overlay(
                                SketchyRectangle(wobble: 1.1, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.35), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            hapticFeedback(.light)
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    isShowingCamera = true
                            } else {
                                    isShowingCameraAlert = true
                            }
                        } label: {
                            VStack(spacing: 12) {
                                SketchedIcon(name: "camera.badge.ellipsis", color: .blue, size: 32)
                                Text("Foto aufnehmen".localized)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.blue)
                            }
                            .padding(.vertical, 24)
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(12)
                            .overlay(
                                SketchyRectangle(wobble: 1.1, overshoot: 4)
                                    .stroke(Color.blue.opacity(0.35), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.premiumScale)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .blue)
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem = newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    processCapturedImage(image)
                } else {
                    await MainActor.run {
                        apiError = "Bild konnte nicht geladen werden.".localized
                    }
                }
            }
        }
    }
    
    private func processCapturedImage(_ originalImage: UIImage) {
        HapticHelper.triggerMedium()
        isProcessingAndAnalyzing = true
        apiError = nil
        streamingText = ""
        
        Task {
            // 1. Run local Apple Vision analysis first
            let localResult = await LocalVisionService.shared.analyzeImageLocally(originalImage)
            
            await MainActor.run {
                self.name = "\(localResult.color) \(localResult.type)"
                self.detectedType = localResult.type
                self.detectedColor = localResult.color
                self.detectedBrand = localResult.brand
                self.detectedLength = localResult.length
                self.detectedPattern = localResult.pattern
                
                var newTags: [String] = []
                if !localResult.color.isEmpty { newTags.append(localResult.color) }
                if !localResult.type.isEmpty { newTags.append(localResult.type) }
                if !localResult.pattern.isEmpty && localResult.pattern != "Einfarbig" && localResult.pattern != "Solid" { newTags.append(localResult.pattern) }
                if !localResult.brand.isEmpty && localResult.brand != "Unbekannt" && localResult.brand != "Unknown" { newTags.append(localResult.brand) }
                if !localResult.length.isEmpty && localResult.length != "N/A" { newTags.append(localResult.length) }
                
                for tag in localResult.tags {
                    if !newTags.contains(tag) && !tag.isEmpty {
                        newTags.append(tag)
                    }
                }
                self.tags = newTags
                
                if let categoryEnum = ClothingCategory(rawValue: localResult.category) {
                    self.selectedCategory = categoryEnum
                }
                
                if let weatherEnum = WeatherSuitability(rawValue: localResult.weatherSuitability) {
                    self.selectedWeather = weatherEnum
                }
                
                self.streamingText = LanguageManager.shared.selectedLanguage == .english
                    ? "Local Analysis Complete. Refining with AI..."
                    : "Lokale Analyse fertig. Verfeinere mit KI..."
            }
            
            // 2. Start background removal concurrently
            async let bgRemovalTask = ImageBackgroundRemover.removeBackground(from: originalImage)
            
            // 3. Start AI analysis concurrently
            async let aiAnalysisTask = geminiService.analyzeClothingStreaming(
                image: originalImage,
                onUpdate: { partialText in
                    DispatchQueue.main.async {
                        self.streamingText = partialText
                    }
                }
            )
            
            // Fetch background removal first
            if let transparentImage = await bgRemovalTask {
                await MainActor.run { self.inputImage = transparentImage }
            } else {
                await MainActor.run { self.inputImage = originalImage }
            }
            
            // 4. Then wait for the AI analysis to finish
            do {
                let aiResult = try await aiAnalysisTask
                
                await MainActor.run {
                    if let result = aiResult {
                        self.name = "\(result.color) \(result.type)"
                        self.detectedType = result.type
                        self.detectedColor = result.color
                        self.detectedBrand = result.brand
                        self.detectedLength = result.length
                        self.detectedPattern = result.pattern
                        
                        var newTags: [String] = []
                        if !result.color.isEmpty { newTags.append(result.color) }
                        if !result.type.isEmpty { newTags.append(result.type) }
                        if !result.pattern.isEmpty && result.pattern != "Einfarbig" && result.pattern != "Solid" { newTags.append(result.pattern) }
                        if !result.brand.isEmpty && result.brand != "Unbekannt" && result.brand != "Unknown" { newTags.append(result.brand) }
                        if !result.length.isEmpty && result.length != "N/A" { newTags.append(result.length) }
                        
                        for tag in result.tags {
                            if !newTags.contains(tag) && !tag.isEmpty {
                                newTags.append(tag)
                            }
                        }
                        self.tags = newTags
                        
                        if let categoryEnum = ClothingCategory(rawValue: result.category) {
                            self.selectedCategory = categoryEnum
                        }
                        
                        if let weatherEnum = WeatherSuitability(rawValue: result.weatherSuitability) {
                            self.selectedWeather = weatherEnum
                        }
                    }
                    isProcessingAndAnalyzing = false
                    HapticHelper.triggerSuccess()
                }
            } catch {
                // Non-blocking fallback: keep local Apple Vision details and just finish
                await MainActor.run {
                    self.streamingText = LanguageManager.shared.selectedLanguage == .english
                        ? "AI offline. Saved with Local Apple Vision details."
                        : "KI offline. Mit lokalen Apple Vision Details gespeichert."
                    isProcessingAndAnalyzing = false
                    HapticHelper.triggerSuccess() // Success because local details are complete
                }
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
                    .disabled(isProcessingAndAnalyzing)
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
                        .disabled(isProcessingAndAnalyzing)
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
                        .disabled(isProcessingAndAnalyzing)
                    }
                }
            }
        }
        .sketchedCard(padding: 16, accentColor: .green)
    }
    
    private var aiStatusCardSection: some View {
        Group {
            if let error = apiError {
                VStack(spacing: 12) {
                    SketchedLabel(title: "KI-ANALYSE FEHLER".localized, iconName: "exclamationmark.octagon.fill", color: .red, size: 14)
                    
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                    
                    Button {
                        retryAnalysis()
                    } label: {
                        HStack {
                            SketchedIcon(name: "arrow.clockwise", color: .black, size: 14)
                            Text("Erneut versuchen".localized)
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.white)
                        .cornerRadius(10)
                    }
                    .buttonStyle(.premiumScale)
                    .disabled(isProcessingAndAnalyzing || inputImage == nil)
                }
                .sketchedCard(padding: 16, accentColor: .red)
            } else if isProcessingAndAnalyzing && !streamingText.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SketchedLabel(title: "KI-STREAM (SSE DATA)".localized, iconName: "cpu.fill", color: .green, size: 14)
                    
                    ScrollView {
                        Text(streamingText)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(.green.opacity(0.9))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(8)
                    }
                    .frame(height: 90)
                }
                .sketchedCard(padding: 16, accentColor: .green)
            }
        }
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
            SketchedLabel(title: "ERWEITERTE KI-ERKENNTE ATTRIBUTE".localized, iconName: "slider.horizontal.3", color: .white.opacity(0.5), size: 14)
            
            VStack(spacing: 10) {
                attributeEditRow(label: "Farbe".localized, text: $detectedColor, icon: "paintpalette", field: .color)
                attributeEditRow(label: "Marke".localized, text: $detectedBrand, icon: "tag", field: .brand)
                attributeEditRow(label: "Muster".localized, text: $detectedPattern, icon: "doc.plaintext", field: .pattern)
                attributeEditRow(label: "Länge/Stil".localized, text: $detectedLength, icon: "ruler", field: .length)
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
    
    // MARK: - Helper Retry
    
    private func retryAnalysis() {
        guard let image = inputImage else { return }
        isProcessingAndAnalyzing = true
        apiError = nil
        streamingText = ""
        
        Task {
            // Get local classification immediately
            let localClassification = await LocalVisionService.shared.classifyImage(image)
            await MainActor.run {
                if let basicTag = localClassification {
                    self.name = "Apple Vision: \(basicTag.capitalized)"
                    self.tags = [basicTag.capitalized]
                }
            }
            
            do {
                if let result = try await geminiService.analyzeClothingStreaming(image: image, onUpdate: { partialText in
                    DispatchQueue.main.async {
                        self.streamingText = partialText
                    }
                }) {
                    await MainActor.run {
                        self.name = "\(result.color) \(result.type)"
                        self.detectedType = result.type
                        self.detectedColor = result.color
                        self.detectedBrand = result.brand
                        self.detectedLength = result.length
                        self.detectedPattern = result.pattern
                        
                        var newTags: [String] = []
                        if !result.color.isEmpty { newTags.append(result.color) }
                        if !result.type.isEmpty { newTags.append(result.type) }
                        if !result.pattern.isEmpty && result.pattern != "Einfarbig" { newTags.append(result.pattern) }
                        if !result.brand.isEmpty && result.brand != "Unbekannt" { newTags.append(result.brand) }
                        if !result.length.isEmpty && result.length != "N/A" { newTags.append(result.length) }
                        
                        for tag in result.tags {
                            if !newTags.contains(tag) && !tag.isEmpty {
                                newTags.append(tag)
                            }
                        }
                        self.tags = newTags
                        
                        if let categoryEnum = ClothingCategory(rawValue: result.category) {
                            self.selectedCategory = categoryEnum
                        }
                        
                        if let weatherEnum = WeatherSuitability(rawValue: result.weatherSuitability) {
                            self.selectedWeather = weatherEnum
                        }
                        self.isProcessingAndAnalyzing = false
                        HapticHelper.triggerSuccess()
                    }
                }
            } catch {
                await MainActor.run {
                    self.apiError = error.localizedDescription
                    self.isProcessingAndAnalyzing = false
                    HapticHelper.triggerError()
                }
            }
        }
    }
}

// MARK: - Camera Image Picker
struct CameraImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) var dismiss
    var sourceType: UIImagePickerController.SourceType = .camera
    var onImagePicked: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraImagePicker

        init(_ parent: CameraImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImagePicked(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
