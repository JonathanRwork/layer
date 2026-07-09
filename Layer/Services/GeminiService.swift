import Foundation
import UIKit
import FirebaseFunctions


enum GeminiError: LocalizedError {
    case rateLimitExceeded(String)
    case invalidServerResponse(String)
    case responseTooLarge(String)
    case modelNotFound(String)
    case apiError(statusCode: Int, message: String)
    
    var errorDescription: String? {
        switch self {
        case .rateLimitExceeded(let msg): return msg
        case .invalidServerResponse(let msg): return msg
        case .responseTooLarge(let msg): return msg
        case .modelNotFound(let msg): return msg
        case .apiError(_, let msg): return msg
        }
    }
}

protocol GeminiServiceProtocol {
    func analyzeClothing(image: UIImage, model: String) async throws -> GeminiService.AnalysisResult?
    func analyzeClothingStreaming(image: UIImage, model: String, onUpdate: @MainActor @escaping (String) -> Void) async throws -> GeminiService.AnalysisResult?
    func generateOutfit(
        weatherTemp: Double,
        apparentTemp: Double,
        humidity: Double,
        windSpeed: Double,
        uvIndex: Double,
        weatherCondition: String,
        weatherDevelopment: String,
        pollenList: [String],
        headSens: String,
        armsSens: String,
        torsoSens: String,
        pelvisSens: String,
        legsSens: String,
        feetSens: String,
        stylePreference: String,
        wardrobeItems: [ClothingItem],
        trendContext: String,
        model: String
    ) async throws -> GeminiService.AIOutfitResponse?
    func extractStructuredTrends(from trendSummary: String, model: String) async throws -> GeminiService.StructuredTrend?
}


extension GeminiServiceProtocol {
    func analyzeClothing(image: UIImage) async throws -> GeminiService.AnalysisResult? {
        return try await analyzeClothing(image: image, model: AIModelConfig.Gemini.visionModel)
    }
    
    func analyzeClothingStreaming(image: UIImage, onUpdate: @MainActor @escaping (String) -> Void) async throws -> GeminiService.AnalysisResult? {
        return try await analyzeClothingStreaming(image: image, model: AIModelConfig.Gemini.visionModel, onUpdate: onUpdate)
    }
    
    func generateOutfit(
        weatherTemp: Double,
        apparentTemp: Double,
        humidity: Double = 0,
        windSpeed: Double = 0,
        uvIndex: Double = 0,
        weatherCondition: String = "",
        weatherDevelopment: String,
        pollenList: [String],
        headSens: String,
        armsSens: String,
        torsoSens: String,
        pelvisSens: String,
        legsSens: String,
        feetSens: String,
        stylePreference: String,
        wardrobeItems: [ClothingItem],
        trendContext: String = ""
    ) async throws -> GeminiService.AIOutfitResponse? {
        return try await generateOutfit(
            weatherTemp: weatherTemp, apparentTemp: apparentTemp, humidity: humidity, windSpeed: windSpeed,
            uvIndex: uvIndex, weatherCondition: weatherCondition, weatherDevelopment: weatherDevelopment,
            pollenList: pollenList, headSens: headSens, armsSens: armsSens, torsoSens: torsoSens,
            pelvisSens: pelvisSens, legsSens: legsSens, feetSens: feetSens, stylePreference: stylePreference,
            wardrobeItems: wardrobeItems, trendContext: trendContext, model: AIModelConfig.Gemini.outfitModel
        )
    }
    
    func extractStructuredTrends(from trendSummary: String) async throws -> GeminiService.StructuredTrend? {
        return try await extractStructuredTrends(from: trendSummary, model: AIModelConfig.Gemini.outfitModel)
    }
}

class GeminiService: GeminiServiceProtocol {
    struct GeminiResponse: Codable {
        struct Candidate: Codable {
            struct Content: Codable {
                struct Part: Codable {
                    let text: String
                }
                let parts: [Part]
            }
            let content: Content
            let finishReason: String?
        }
        let candidates: [Candidate]
    }
    
    struct AnalysisResult: Codable {
        let color: String
        let type: String
        let length: String
        let brand: String
        let pattern: String // "Einfarbig", "Gestreift", "Kariert", "Gepunktet", "Bedruckt", etc.
        let category: String // "top", "bottom", "shoes", "outerwear", "accessory"
        let weatherSuitability: String // "freezing", "cold", "mild", "hot", "rainy"
        let tags: [String]
    }
    
    // MARK: - Security Constants
    
    
    
    func analyzeClothing(image: UIImage, model: String = AIModelConfig.Gemini.visionModel) async throws -> AnalysisResult? {
        // Rate Limiting: max 10 Analysen pro Minute
        guard RateLimiter.shared.isAllowed(action: "gemini_analyze", maxRequests: 10, perSeconds: 60) else {
            let errorMsg = LanguageManager.shared.selectedLanguage == .english 
                ? "Too many requests. Please wait a moment." 
                : "Zu viele Anfragen. Bitte warte einen Moment."
            throw GeminiError.rateLimitExceeded(errorMsg)
        }
        
        let imageData: Data? = await Task.detached(priority: .userInitiated) {
            let resized = image.resized(toMaxDimension: 512)
            return resized.jpegData(compressionQuality: 0.5)
        }.value
        guard let safeImageData = imageData else { return nil }
        let base64Image = safeImageData.base64EncodedString()
        let prompt = GeminiPromptBuilder.getAnalyzeClothingPrompt(language: LanguageManager.shared.selectedLanguage)
        let payload: [String: Any] = [
            "contents": [ [ "parts": [ ["text": prompt], ["inlineData": ["mimeType": "image/jpeg", "data": base64Image]] ] ] ],
            "generationConfig": [ "responseMimeType": "application/json" ]
        ]
        
        let functionData: [String: Any] = ["model": model, "payload": payload]
        let result = try await Functions.functions().httpsCallable("proxyGemini").call(functionData)
        
        guard let resultDict = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: resultDict, options: []) else {
            let errorMsg = LanguageManager.shared.selectedLanguage == .english ? "Invalid server response." : "Ungültige Server-Antwort."
            throw GeminiError.invalidServerResponse(errorMsg)
        }
        
        let apiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard var jsonString = apiResponse.candidates.first?.content.parts.first?.text else {
            return nil
        }
        
        jsonString = GeminiService.cleanJSON(jsonString)
        guard let jsonData = jsonString.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(AnalysisResult.self, from: jsonData)
    }
    
    func analyzeClothingStreaming(image: UIImage, model: String = AIModelConfig.Gemini.visionModel, onUpdate: @MainActor @escaping (String) -> Void) async throws -> AnalysisResult? {
        // Rate Limiting
        guard RateLimiter.shared.isAllowed(action: "gemini_analyze_stream", maxRequests: 10, perSeconds: 60) else {
            let errorMsg = LanguageManager.shared.selectedLanguage == .english 
                ? "Too many requests. Please wait a moment." 
                : "Zu viele Anfragen. Bitte warte einen Moment."
            throw GeminiError.rateLimitExceeded(errorMsg)
        }
        
        // try InputValidator.validateImage(image) // removed to speed up processing
        
        let startMsg = LanguageManager.shared.selectedLanguage == .english ? "Analyzing item..." : "Analysiere Kleidungsstück..."
        let endMsg = LanguageManager.shared.selectedLanguage == .english ? "Analysis complete." : "Analyse abgeschlossen."
        
        do {
            await MainActor.run { onUpdate(startMsg) }
            let result = try await analyzeClothing(image: image, model: model)
            await MainActor.run { onUpdate(endMsg) }
            return result
        } catch {
            if error is GeminiError {
                throw error
            }
            return try await analyzeClothingWithCleaning(image: image, model: model, onUpdate: onUpdate)
        }
    }
    
    /// Fallback-Analyse mit robusterem JSON-Parsing
    private func analyzeClothingWithCleaning(image: UIImage, model: String, onUpdate: @MainActor @escaping (String) -> Void) async throws -> AnalysisResult? {
        let imageData: Data? = await Task.detached(priority: .userInitiated) {
            let resized = image.resized(toMaxDimension: 512)
            return resized.jpegData(compressionQuality: 0.5)
        }.value
        guard let safeImageData = imageData else { return nil }
        
        let base64Image = safeImageData.base64EncodedString()
        let prompt = GeminiPromptBuilder.getAnalyzeClothingPrompt(language: LanguageManager.shared.selectedLanguage)
        let payload: [String: Any] = [
            "contents": [ [ "parts": [ ["text": prompt], ["inlineData": ["mimeType": "image/jpeg", "data": base64Image]] ] ] ],
            "generationConfig": [ "responseMimeType": "application/json" ]
        ]
        
        let functionData: [String: Any] = ["model": model, "payload": payload]
        let result = try await Functions.functions().httpsCallable("proxyGemini").call(functionData)
        
        guard let resultDict = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: resultDict, options: []) else {
            let errorMsg = LanguageManager.shared.selectedLanguage == .english ? "Invalid server response." : "Ungültige Server-Antwort."
            throw GeminiError.invalidServerResponse(errorMsg)
        }
        
        let apiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard var jsonString = apiResponse.candidates.first?.content.parts.first?.text else {
            return nil
        }
        
        // JSON-Cleaning: Markdown-Fences und Whitespace entfernen
        jsonString = GeminiService.cleanJSON(jsonString)
        
        await MainActor.run { onUpdate(jsonString) }
        
        guard let jsonData = jsonString.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(AnalysisResult.self, from: jsonData)
    }
    
    /// Bereinigt JSON-Strings von Markdown-Formatting und Whitespace
    private static func cleanJSON(_ input: String) -> String {
        var cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines)
        // ```json ... ``` entfernen
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        } else if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    struct AIOutfitResponse: Codable {
        let top: String
        let bottom: String
        let shoes: String
        let outerwear: String?
        let accessory: String?
        let summary: String
        let accessoriesRecommendation: String
        let generalRecommendations: [String]
        let trendNote: String?
        
        enum CodingKeys: String, CodingKey {
            case top, bottom, shoes, outerwear, accessory, summary
            case accessoriesRecommendation, generalRecommendations, trendNote
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            top = (try? container.decode(String.self, forKey: .top)) ?? ""
            bottom = (try? container.decode(String.self, forKey: .bottom)) ?? ""
            shoes = (try? container.decode(String.self, forKey: .shoes)) ?? ""
            outerwear = try container.decodeIfPresent(String.self, forKey: .outerwear)
            accessory = try container.decodeIfPresent(String.self, forKey: .accessory)
            summary = (try? container.decode(String.self, forKey: .summary)) ?? ""
            accessoriesRecommendation = (try? container.decode(String.self, forKey: .accessoriesRecommendation)) ?? ""
            generalRecommendations = (try? container.decode([String].self, forKey: .generalRecommendations)) ?? []
            trendNote = try container.decodeIfPresent(String.self, forKey: .trendNote)
        }
    }
    
    func generateOutfit(
        weatherTemp: Double,
        apparentTemp: Double,
        humidity: Double = 0,
        windSpeed: Double = 0,
        uvIndex: Double = 0,
        weatherCondition: String = "",
        weatherDevelopment: String,
        pollenList: [String],
        headSens: String,
        armsSens: String,
        torsoSens: String,
        pelvisSens: String,
        legsSens: String,
        feetSens: String,
        stylePreference: String,
        wardrobeItems: [ClothingItem],
        trendContext: String = "",
        model: String = AIModelConfig.Gemini.outfitModel
    ) async throws -> AIOutfitResponse? {
        let isEnglish = LanguageManager.shared.selectedLanguage == .english
        let sanitizedCondition = (try? InputValidator.sanitizeText(weatherCondition, maxLength: 200, fieldName: "Wetterbedingung")) ?? weatherCondition
        let sanitizedStyle = (try? InputValidator.sanitizeText(stylePreference, maxLength: 50, fieldName: "Stil")) ?? "Regular"
        // Rate Limiting: max 5 Outfit-Generierungen pro Minute
        guard RateLimiter.shared.isAllowed(action: "gemini_outfit", maxRequests: 5, perSeconds: 60) else {
            let errorMsg = isEnglish 
                ? "Too many requests. Please wait a moment." 
                : "Zu viele Anfragen. Bitte warte einen Moment."
            throw GeminiError.rateLimitExceeded(errorMsg)
        }
        
        
        
        
        let wardrobeDescriptions = wardrobeItems.map { item in
            let safeName = (try? InputValidator.sanitizeText(item.name, maxLength: 200, fieldName: "Name")) ?? item.name
            let safeColor = item.color.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Farbe") } ?? "N/A"
            let safePattern = item.pattern.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Muster") } ?? "N/A"
            let safeLength = item.length.flatMap { try? InputValidator.sanitizeText($0, maxLength: 50, fieldName: "Länge") } ?? "N/A"
            let safeType = item.type.flatMap { try? InputValidator.sanitizeText($0, maxLength: 100, fieldName: "Typ") } ?? "N/A"
            return "- \(safeName) | Category: \(item.category.rawValue) | Type: \(safeType) | Length: \(safeLength) | Weather: \(item.weatherType.rawValue) (\(item.weatherType.displayName)) | Color: \(safeColor) | Pattern: \(safePattern)"
        }.joined(separator: "\n")
        
        var sensitivityRules: [String] = []
        if headSens == "cold" {
            sensitivityRules.append(isEnglish ? "Head/Neck gets cold quickly → recommend hat/scarf at temps < 16°C." : "Kopf/Nacken friert schnell → Mütze/Schal bei Temps < 16°C empfehlen.")
        } else if headSens == "warm" {
            sensitivityRules.append(isEnglish ? "Head/Neck gets warm quickly → do not recommend thick headwear." : "Kopf/Nacken wird schnell warm → keine dicken Kopfbedeckungen.")
        }
        if armsSens == "cold" {
            sensitivityRules.append(isEnglish ? "Arms get cold quickly → always long sleeve or jacket; no t-shirt alone." : "Arme frieren schnell → immer Langarm oder Jacke; kein T-Shirt ohne weiteres.")
        } else if armsSens == "warm" {
            sensitivityRules.append(isEnglish ? "Arms get warm quickly → prefer short sleeve (T-Shirt, tank top)." : "Arme werden schnell warm → Kurzarm bevorzugen (T-Shirt, Tank-Top).")
        }
        if torsoSens == "cold" {
            sensitivityRules.append(isEnglish ? "Torso gets cold quickly → recommend extra layers, thick sweater or warm jacket." : "Torso friert schnell → extra Schichten, dicke Pullover oder wärmende Jacke empfehlen.")
        } else if torsoSens == "warm" {
            sensitivityRules.append(isEnglish ? "Torso gets warm quickly → prefer light, airy tops, no heavy jackets." : "Torso wird schnell warm → leichte, luftige Oberteile bevorzugen, keine schweren Jacken.")
        }
        if pelvisSens == "cold" {
            sensitivityRules.append(isEnglish ? "Pelvis/butt gets cold quickly → recommend long jacket covering hips." : "Becken/Gesäß friert schnell → lange Jacke die Hüften bedeckt empfehlen.")
        }
        if legsSens == "cold" {
            sensitivityRules.append(isEnglish ? "Legs get cold quickly → ALWAYS long pants, never shorts." : "Beine frieren schnell → IMMER lange Hosen, niemals Shorts.")
        } else if legsSens == "warm" {
            sensitivityRules.append(isEnglish ? "Legs get warm quickly → prefer shorts in mild/warm weather." : "Beine werden schnell warm → kurze Hosen bei mildem/warmem Wetter bevorzugen.")
        }
        if feetSens == "cold" {
            sensitivityRules.append(isEnglish ? "Feet get cold quickly → closed, warming shoes/boots; no sandals." : "Füße frieren schnell → geschlossene, wärmende Schuhe/Boots; keine Sandalen.")
        } else if feetSens == "warm" {
            sensitivityRules.append(isEnglish ? "Feet get warm quickly → prefer breathable sneakers or sandals." : "Füße werden schnell warm → atmungsaktive Sneaker oder Sandalen bevorzugen.")
        }
        let sensitivityBlock = sensitivityRules.isEmpty 
            ? (isEnglish ? "No specific sensitivities." : "Keine besonderen Empfindlichkeiten.") 
            : sensitivityRules.joined(separator: "\n")
        
        let prompt = GeminiPromptBuilder.getGenerateOutfitPrompt(
            language: LanguageManager.shared.selectedLanguage,
            weatherTemp: weatherTemp,
            apparentTemp: apparentTemp,
            humidity: humidity,
            windSpeed: windSpeed,
            uvIndex: uvIndex,
            weatherCondition: sanitizedCondition,
            weatherDevelopment: weatherDevelopment,
            pollenList: pollenList,
            sensitivityBlock: sensitivityBlock,
            stylePreference: sanitizedStyle,
            wardrobeDescriptions: wardrobeDescriptions,
            trendContext: trendContext
        )
        
        let payload: [String: Any] = [
            "contents": [ [ "parts": [ ["text": prompt] ] ] ],
            "generationConfig": [ "responseMimeType": "application/json" ]
        ]
        
        let functionData: [String: Any] = ["model": model, "payload": payload]
        let result = try await Functions.functions().httpsCallable("proxyGemini").call(functionData)
        
        guard let resultDict = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: resultDict, options: []) else {
            let errorMsg = isEnglish ? "Invalid server response." : "Ungültige Server-Antwort."
            throw GeminiError.invalidServerResponse(errorMsg)
        }
        
        let apiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard var jsonString = apiResponse.candidates.first?.content.parts.first?.text else {
            return nil
        }
        
        jsonString = GeminiService.cleanJSON(jsonString)
        guard let jsonData = jsonString.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(AIOutfitResponse.self, from: jsonData)
    }
    
    // MARK: - Structured Trend Analysis
    
    struct StructuredTrend: Codable {
        let trendColor: String
        let trendColorHex: String
        let trendColorSourceUrl: String?
        
        struct KeyItem: Codable {
            let name: String
            let sourceUrl: String?
            
            enum CodingKeys: String, CodingKey {
                case name, sourceUrl
            }
            
            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                name = (try? container.decode(String.self, forKey: .name)) ?? ""
                sourceUrl = try container.decodeIfPresent(String.self, forKey: .sourceUrl)
            }
        }
        let keyItems: [KeyItem]
        
        enum CodingKeys: String, CodingKey {
            case trendColor, trendColorHex, trendColorSourceUrl, keyItems
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            trendColor = (try? container.decode(String.self, forKey: .trendColor)) ?? "Cobaltblau"
            trendColorHex = (try? container.decode(String.self, forKey: .trendColorHex)) ?? "#0047AB"
            trendColorSourceUrl = try container.decodeIfPresent(String.self, forKey: .trendColorSourceUrl)
            keyItems = (try? container.decode([KeyItem].self, forKey: .keyItems)) ?? []
        }
    }
    
    func extractStructuredTrends(from trendSummary: String, model: String = AIModelConfig.Gemini.outfitModel) async throws -> StructuredTrend? {
        guard !trendSummary.isEmpty else { return nil }
        
        let isEnglish = LanguageManager.shared.selectedLanguage == .english
        // Rate Limiting
        guard RateLimiter.shared.isAllowed(action: "gemini_trends", maxRequests: 5, perSeconds: 60) else {
            let errorMsg = isEnglish 
                ? "Too many requests. Please wait a moment." 
                : "Zu viele Anfragen. Bitte warte einen Moment."
            throw GeminiError.rateLimitExceeded(errorMsg)
        }
        
        
        
        
        
        let prompt = GeminiPromptBuilder.getExtractTrendsPrompt(language: LanguageManager.shared.selectedLanguage, trendSummary: trendSummary)
        
        let payload: [String: Any] = [
            "contents": [ [ "parts": [ ["text": prompt] ] ] ],
            "generationConfig": [ "responseMimeType": "application/json" ]
        ]
        
        let functionData: [String: Any] = ["model": model, "payload": payload]
        let result = try await Functions.functions().httpsCallable("proxyGemini").call(functionData)
        
        guard let resultDict = result.data as? [String: Any],
              let data = try? JSONSerialization.data(withJSONObject: resultDict, options: []) else {
            let errorMsg = isEnglish ? "Invalid server response." : "Ungültige Server-Antwort."
            throw GeminiError.invalidServerResponse(errorMsg)
        }
        
        let apiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard var jsonString = apiResponse.candidates.first?.content.parts.first?.text else {
            return nil
        }
        
        jsonString = GeminiService.cleanJSON(jsonString)
        guard let jsonData = jsonString.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(StructuredTrend.self, from: jsonData)
    }
}
