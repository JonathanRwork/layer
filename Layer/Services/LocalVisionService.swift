import Foundation
import UIKit
import Vision

class LocalVisionService {
    static let shared = LocalVisionService()
    
    private struct LocalColor {
        let nameDE: String
        let nameEN: String
        let r: Int
        let g: Int
        let b: Int
    }
    
    private let colors = [
        LocalColor(nameDE: "Schwarz", nameEN: "Black", r: 25, g: 25, b: 25),
        LocalColor(nameDE: "Weiß", nameEN: "White", r: 240, g: 240, b: 240),
        LocalColor(nameDE: "Grau", nameEN: "Grey", r: 130, g: 130, b: 130),
        LocalColor(nameDE: "Rot", nameEN: "Red", r: 200, g: 45, b: 45),
        LocalColor(nameDE: "Blau", nameEN: "Blue", r: 45, g: 85, b: 205),
        LocalColor(nameDE: "Grün", nameEN: "Green", r: 45, g: 165, b: 85),
        LocalColor(nameDE: "Gelb", nameEN: "Yellow", r: 245, g: 205, b: 45),
        LocalColor(nameDE: "Braun", nameEN: "Brown", r: 115, g: 75, b: 35),
        LocalColor(nameDE: "Pink", nameEN: "Pink", r: 235, g: 105, b: 175),
        LocalColor(nameDE: "Lila", nameEN: "Purple", r: 125, g: 45, b: 175),
        LocalColor(nameDE: "Orange", nameEN: "Orange", r: 235, g: 115, b: 35),
        LocalColor(nameDE: "Beige", nameEN: "Beige", r: 225, g: 205, b: 175)
    ]
    
    private let brandKeywords = [
        "nike", "adidas", "puma", "under armour", "reebok", "champion", "supreme", "stussy",
        "levis", "wrangler", "diesel", "calvin klein", "tommy hilfiger", "ralph lauren", "lacoste",
        "zara", "h&m", "uniqlo", "gucci", "prada", "versace", "balenciaga", "patagonia", "north face",
        "columbia", "carhartt", "moncler", "stone island", "vans", "converse", "fila", "asics"
    ]
    
    // Legacy support for older references if needed
    func classifyImage(_ image: UIImage) async -> String? {
        guard let cgImage = image.cgImage else { return nil }
        return await withCheckedContinuation { continuation in
            let request = VNClassifyImageRequest { request, error in
                guard let results = request.results as? [VNClassificationObservation],
                      let topResult = results.first(where: { $0.confidence > 0.3 }) else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: topResult.identifier)
            }
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
    
    /// Full local analysis using Vision Classification, OCR, and Dominant Color analysis.
    /// Delivers details in the exact same format as the Gemini AI response.
    func analyzeImageLocally(_ image: UIImage) async -> GeminiService.AnalysisResult {
        let isEnglish = LanguageManager.shared.selectedLanguage == .english
        guard let cgImage = image.cgImage else {
            return createFallbackResult(isEnglish: isEnglish)
        }
        
        // Run OCR and classification in parallel
        async let ocrResults = performOCR(on: cgImage)
        async let classifications = performClassification(on: cgImage)
        let dominantColor = getDominantColor(from: image, isEnglish: isEnglish)
        
        let resolvedOCR = await ocrResults
        let resolvedClassifications = await classifications
        
        // 1. Brand Detection from OCR text extraction
        var detectedBrand = isEnglish ? "Unknown" : "Unbekannt"
        for line in resolvedOCR {
            let lowercased = line.lowercased()
            for brand in brandKeywords {
                if lowercased.contains(brand) {
                    detectedBrand = brand.capitalized
                    break
                }
            }
            if detectedBrand != (isEnglish ? "Unknown" : "Unbekannt") { break }
        }
        
        // 2. Classify clothing category & type
        var category = "top"
        var type = isEnglish ? "Top" : "Oberteil"
        var pattern = isEnglish ? "Solid" : "Einfarbig"
        
        // Check observations above 5% confidence
        let relevantObservations = resolvedClassifications.filter { $0.confidence > 0.05 }
        
        // First, check for specific keywords in labels
        for obs in relevantObservations {
            let id = obs.identifier.lowercased()
            
            // Shoes
            if id.contains("shoe") || id.contains("sneaker") || id.contains("boot") || id.contains("sandal") || id.contains("loafer") || id.contains("clog") || id.contains("footwear") {
                category = "shoes"
                if id.contains("sandal") {
                    type = isEnglish ? "Sandals" : "Sandale"
                } else if id.contains("boot") {
                    type = isEnglish ? "Boots" : "Stiefel"
                } else if id.contains("sneaker") {
                    type = isEnglish ? "Sneakers" : "Sneaker"
                } else {
                    type = isEnglish ? "Shoes" : "Schuhe"
                }
                break
            }
            // Outerwear
            if id.contains("jacket") || id.contains("coat") || id.contains("overcoat") || id.contains("windbreaker") || id.contains("parka") || id.contains("raincoat") {
                category = "outerwear"
                if id.contains("coat") {
                    type = isEnglish ? "Coat" : "Mantel"
                } else if id.contains("raincoat") {
                    type = isEnglish ? "Rain Jacket" : "Regenjacke"
                } else {
                    type = isEnglish ? "Jacket" : "Jacke"
                }
                break
            }
            // Bottoms
            if id.contains("pant") || id.contains("trouser") || id.contains("jean") || id.contains("shorts") || id.contains("skirt") || id.contains("leggings") {
                category = "bottom"
                if id.contains("shorts") {
                    type = isEnglish ? "Shorts" : "Shorts"
                } else if id.contains("skirt") {
                    type = isEnglish ? "Skirt" : "Rock"
                } else if id.contains("jean") {
                    type = isEnglish ? "Jeans" : "Jeans"
                } else {
                    type = isEnglish ? "Pants" : "Hose"
                }
                break
            }
            // Tops
            if id.contains("shirt") || id.contains("t-shirt") || id.contains("tee") || id.contains("sweater") || id.contains("sweatshirt") || id.contains("cardigan") || id.contains("blouse") || id.contains("pullover") || id.contains("jersey") {
                category = "top"
                if id.contains("sweater") || id.contains("pullover") || id.contains("sweatshirt") {
                    type = isEnglish ? "Sweater" : "Pullover"
                } else if id.contains("cardigan") {
                    type = isEnglish ? "Cardigan" : "Strickjacke"
                } else if id.contains("t-shirt") || id.contains("tee") {
                    type = isEnglish ? "T-Shirt" : "T-Shirt"
                } else if id.contains("blouse") {
                    type = isEnglish ? "Blouse" : "Bluse"
                } else {
                    type = isEnglish ? "Shirt" : "Hemd"
                }
                break
            }
            // Accessories
            if id.contains("hat") || id.contains("cap") || id.contains("beanie") || id.contains("scarf") || id.contains("glove") || id.contains("belt") || id.contains("sunglasses") || id.contains("backpack") || id.contains("handbag") {
                category = "accessory"
                if id.contains("hat") || id.contains("cap") || id.contains("beanie") {
                    type = isEnglish ? "Hat" : "Mütze"
                } else if id.contains("scarf") {
                    type = isEnglish ? "Scarf" : "Schal"
                } else if id.contains("sunglasses") {
                    type = isEnglish ? "Sunglasses" : "Sonnenbrille"
                } else {
                    type = isEnglish ? "Accessory" : "Accessoire"
                }
                break
            }
        }
        
        // Pattern classification
        for obs in relevantObservations {
            let id = obs.identifier.lowercased()
            if id.contains("stripe") {
                pattern = isEnglish ? "Striped" : "Gestreift"
                break
            } else if id.contains("check") || id.contains("plaid") || id.contains("tartan") {
                pattern = isEnglish ? "Plaid" : "Kariert"
                break
            } else if id.contains("spot") || id.contains("dot") {
                pattern = isEnglish ? "Polka Dot" : "Gepunktet"
                break
            } else if id.contains("print") || id.contains("pattern") || id.contains("graphic") {
                pattern = isEnglish ? "Printed" : "Bedruckt"
                break
            }
        }
        
        // Determine Length
        var length = "Mittel"
        if !isEnglish {
            if category == "bottom" {
                length = (type == "Shorts" || type == "Rock") ? "Kurz" : "Lang"
            } else if category == "top" {
                length = (type == "T-Shirt") ? "Kurz" : (type == "Pullover" || type == "Strickjacke") ? "Lang" : "Mittel"
            } else if category == "outerwear" {
                length = (type == "Mantel") ? "Lang" : "Mittel"
            } else {
                length = "N/A"
            }
        } else {
            if category == "bottom" {
                length = (type == "Shorts" || type == "Skirt") ? "Short" : "Long"
            } else if category == "top" {
                length = (type == "T-Shirt") ? "Short" : (type == "Sweater" || type == "Cardigan") ? "Long" : "Medium"
            } else if category == "outerwear" {
                length = (type == "Coat") ? "Long" : "Medium"
            } else {
                length = "N/A"
            }
        }
        
        // Determine Weather Suitability
        var weatherSuitability = "mild"
        if category == "outerwear" || type == "Pullover" || type == "Sweater" || type == "Strickjacke" || type == "Cardigan" || type == "Stiefel" || type == "Boots" || type == "Mütze" || type == "Hat" || type == "Schal" || type == "Scarf" {
            weatherSuitability = "cold"
        } else if type == "T-Shirt" || type == "Shorts" || type == "Rock" || type == "Skirt" || type == "Sandale" || type == "Sandals" {
            weatherSuitability = "hot"
        } else if type == "Regenjacke" || type == "Rain Jacket" {
            weatherSuitability = "rainy"
        }
        
        // Generate Tags
        var tags = [dominantColor, type]
        if pattern != (isEnglish ? "Solid" : "Einfarbig") {
            tags.append(pattern)
        }
        if detectedBrand != (isEnglish ? "Unknown" : "Unbekannt") {
            tags.append(detectedBrand)
        }
        
        if weatherSuitability == "cold" {
            tags.append(isEnglish ? "Winter" : "Winter")
            tags.append(isEnglish ? "Warm" : "Wärmend")
        } else if weatherSuitability == "hot" {
            tags.append(isEnglish ? "Summer" : "Sommer")
            tags.append(isEnglish ? "Lightweight" : "Luftig")
        } else {
            tags.append(isEnglish ? "Casual" : "Freizeit")
        }
        
        return GeminiService.AnalysisResult(
            color: dominantColor,
            type: type,
            length: length,
            brand: detectedBrand,
            pattern: pattern,
            category: category,
            weatherSuitability: weatherSuitability,
            tags: tags
        )
    }
    
    private func createFallbackResult(isEnglish: Bool) -> GeminiService.AnalysisResult {
        return GeminiService.AnalysisResult(
            color: isEnglish ? "Grey" : "Grau",
            type: isEnglish ? "Clothing Item" : "Kleidungsstück",
            length: "Mittel",
            brand: isEnglish ? "Unknown" : "Unbekannt",
            pattern: isEnglish ? "Solid" : "Einfarbig",
            category: "top",
            weatherSuitability: "mild",
            tags: [isEnglish ? "Grey" : "Grau", isEnglish ? "Clothing" : "Kleidung"]
        )
    }
    
    // MARK: - OCR Helper
    private func performOCR(on cgImage: CGImage) async -> [String] {
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard let results = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                let text = results.compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: text)
            }
            request.recognitionLevel = .accurate
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }
    }
    
    // MARK: - Image Classification Helper
    private func performClassification(on cgImage: CGImage) async -> [VNClassificationObservation] {
        return await withCheckedContinuation { continuation in
            let request = VNClassifyImageRequest { request, error in
                guard let results = request.results as? [VNClassificationObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                continuation.resume(returning: results)
            }
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }
    }
    
    // MARK: - Dominant Color Helper
    private func getDominantColor(from image: UIImage, isEnglish: Bool) -> String {
        guard let cgImage = image.cgImage else {
            return isEnglish ? "Grey" : "Grau"
        }
        
        let width = 16
        let height = 16
        let bitsPerComponent = 8
        let bytesPerRow = width * 4
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return isEnglish ? "Grey" : "Grau"
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        var colorCounts: [Int: Int] = [:]
        
        for y in 0..<height {
            for x in 0..<width {
                let offset = (y * width + x) * 4
                let r = Int(pixelData[offset])
                let g = Int(pixelData[offset + 1])
                let b = Int(pixelData[offset + 2])
                let a = Int(pixelData[offset + 3])
                
                // Skip transparent pixels (background removed)
                if a < 50 { continue }
                
                // Find closest color
                var minDistance = Double.infinity
                var closestIndex = 2 // Default: Grau
                
                for (index, localColor) in colors.enumerated() {
                    let dr = Double(r - localColor.r)
                    let dg = Double(g - localColor.g)
                    let db = Double(b - localColor.b)
                    let distance = dr*dr + dg*dg + db*db
                    if distance < minDistance {
                        minDistance = distance
                        closestIndex = index
                    }
                }
                
                colorCounts[closestIndex, default: 0] += 1
            }
        }
        
        if let bestIndex = colorCounts.max(by: { $0.value < $1.value })?.key {
            return isEnglish ? colors[bestIndex].nameEN : colors[bestIndex].nameDE
        }
        
        return isEnglish ? "Grey" : "Grau"
    }
}
