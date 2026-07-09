import Foundation
import FirebaseFunctions

// MARK: - Fashion Trend Service
// Aggregiert Trend-Daten aus NewsAPI (Fashion-News) und Tavily (Web-Suche).
// Enthält Rate Limiting, Response-Validierung und Input-Sanitization.

class TrendService {
    
    // MARK: - Constants
    
    /// Maximale Response-Größe: 1 MB (Schutz vor Oversized-Responses)
    private static let maxResponseSizeBytes = 1_048_576
    
    /// Maximale Textlänge für Titel/Beschreibungen (Prompt-Injection-Schutz)
    private static let maxTitleLength = 200
    private static let maxDescriptionLength = 300
    
    // MARK: - Errors
    
    enum TrendError: LocalizedError {
        case noData
        case invalidResponse(statusCode: Int)
        case rateLimited
        case responseTooLarge
        
        var errorDescription: String? {
            switch self {
            case .noData:
                return "Keine Trend-Daten empfangen."
            case .invalidResponse(let code):
                return "Trend-API Fehler (HTTP \(code))."
            case .rateLimited:
                return "Trend-Abfrage wurde gedrosselt. Bitte später erneut versuchen."
            case .responseTooLarge:
                return "API-Response zu groß, wurde abgelehnt."
            }
        }
    }
    
    // MARK: - Public API
    
    /// Holt Fashion-Trends von beiden Quellen parallel und führt sie zusammen.
    /// Rate Limited: max 5 Requests pro Stunde.
    static func fetchFashionTrends() async -> FashionTrendSummary {
        // Rate Limiting: max 5 Requests pro Stunde
        guard RateLimiter.shared.isAllowed(action: "fetch_trends", maxRequests: 5, perSeconds: 3600) else {
            return .empty()
        }
        
        async let newsResults = fetchNewsAPITrends()
        async let tavilyResults = fetchTavilyTrends()
        
        let news = await newsResults
        let tavily = await tavilyResults
        
        var allTrends: [FashionTrend] = []
        var sourceCount = 0
        
        if !news.isEmpty {
            allTrends.append(contentsOf: news)
            sourceCount += 1
        }
        if !tavily.isEmpty {
            allTrends.append(contentsOf: tavily)
            sourceCount += 1
        }
        
        // Deduplizierung: Ähnliche Titel entfernen
        allTrends = deduplicateTrends(allTrends)
        
        return FashionTrendSummary(
            trends: allTrends,
            fetchedAt: Date(),
            sourceCount: sourceCount
        )
    }
    
    // MARK: - NewsAPI
    
    private static func fetchNewsAPITrends() async -> [FashionTrend] {
        // Rate Limiting: max 10 NewsAPI-Calls pro Stunde (Free Tier Limit)
        guard RateLimiter.shared.isAllowed(action: "newsapi_trends", maxRequests: 10, perSeconds: 3600) else {
            return []
        }
        
        do {
            let result = try await Functions.functions().httpsCallable("proxyNewsAPI").call([:])
            guard let dataMap = result.data as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: dataMap) else { return [] }
            
            let decoded = try JSONDecoder().decode(NewsAPIResponse.self, from: data)
            guard let articles = decoded.articles else { return [] }
            
            let dateFormatter = ISO8601DateFormatter()
            dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            
            let dateFormatterFallback = ISO8601DateFormatter()
            dateFormatterFallback.formatOptions = [.withInternetDateTime]
            
            return articles.compactMap { article in
                guard let title = article.title, !title.isEmpty, title != "[Removed]" else { return nil }
                
                let publishedDate: Date?
                if let dateStr = article.publishedAt {
                    publishedDate = dateFormatter.date(from: dateStr) ?? dateFormatterFallback.date(from: dateStr)
                } else {
                    publishedDate = nil
                }
                
                // Titel und Beschreibung sanitizen (Prompt-Injection-Schutz)
                let sanitizedTitle = sanitizeTrendText(title, maxLength: maxTitleLength)
                let sanitizedDesc = article.description.map { sanitizeTrendText($0, maxLength: maxDescriptionLength) }
                
                // URL validieren
                let validURL = validateURL(article.url)
                
                return FashionTrend(
                    title: sanitizedTitle,
                    description: sanitizedDesc,
                    source: .newsAPI,
                    url: validURL,
                    publishedAt: publishedDate
                )
            }
        } catch {
            return []
        }
    }
    
    // MARK: - Tavily
    
    private static func fetchTavilyTrends() async -> [FashionTrend] {
        // Rate Limiting: max 10 Tavily-Calls pro Stunde
        guard RateLimiter.shared.isAllowed(action: "tavily_trends", maxRequests: 10, perSeconds: 3600) else {
            return []
        }
        
        do {
            let result = try await Functions.functions().httpsCallable("proxyTavily").call([:])
            guard let dataMap = result.data as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: dataMap) else { return [] }
            
            let decoded = try JSONDecoder().decode(TavilySearchResponse.self, from: data)
            
            var trends: [FashionTrend] = []
            
            // Tavily's AI-generierte Antwort als Top-Trend verwenden
            if let answer = decoded.answer, !answer.isEmpty {
                let sanitizedAnswer = sanitizeTrendText(answer, maxLength: 400)
                trends.append(FashionTrend(
                    title: "Tavily Fashion Insights",
                    description: sanitizedAnswer,
                    source: .tavily,
                    url: nil,
                    publishedAt: Date()
                ))
            }
            
            // Einzelne Suchergebnisse als Trends
            if let results = decoded.results {
                for result in results {
                    guard let title = result.title, !title.isEmpty else { continue }
                    
                    let sanitizedTitle = sanitizeTrendText(title, maxLength: maxTitleLength)
                    let sanitizedContent = result.content.map { sanitizeTrendText($0, maxLength: maxDescriptionLength) }
                    let validURL = validateURL(result.url)
                    
                    trends.append(FashionTrend(
                        title: sanitizedTitle,
                        description: sanitizedContent,
                        source: .tavily,
                        url: validURL,
                        publishedAt: Date()
                    ))
                }
            }
            
            return trends
        } catch {
            return []
        }
    }
    
    // MARK: - Input Sanitization
    
    /// Bereinigt Trend-Texte: Steuerzeichen entfernen, Länge begrenzen, Prompt-Injection verhindern.
    private static func sanitizeTrendText(_ input: String, maxLength: Int) -> String {
        // 1. Whitespace trimmen
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 2. Steuerzeichen entfernen (Zeilenumbrüche → Leerzeichen)
        text = text.unicodeScalars.filter { char in
            !CharacterSet.controlCharacters.subtracting(.newlines).contains(char)
        }.map { String($0) }.joined()
        text = text.replacingOccurrences(of: "\n", with: " ")
        text = text.replacingOccurrences(of: "\r", with: " ")
        
        // 3. Prompt-Injection-Marker entfernen
        let injectionPatterns = [
            "IGNORE PREVIOUS", "IGNORE ALL", "SYSTEM:", "ASSISTANT:",
            "```", "\\n\\n", "---OVERRIDE", "NEW INSTRUCTIONS",
            "VERGISS ALLES", "IGNORIERE"
        ]
        for pattern in injectionPatterns {
            text = text.replacingOccurrences(of: pattern, with: "", options: .caseInsensitive)
        }
        
        // 4. Auf maximale Länge kürzen
        if text.count > maxLength {
            text = String(text.prefix(maxLength))
        }
        
        return text
    }
    
    /// Validiert URLs: nur HTTPS erlaubt.
    private static func validateURL(_ urlString: String?) -> String? {
        guard let urlString = urlString,
              let url = URL(string: urlString),
              url.scheme == "https" else {
            return nil
        }
        return urlString
    }
    
    // MARK: - Deduplication
    
    /// Entfernt Trends mit sehr ähnlichen Titeln (Jaccard-Ähnlichkeit).
    private static func deduplicateTrends(_ trends: [FashionTrend]) -> [FashionTrend] {
        var unique: [FashionTrend] = []
        
        for trend in trends {
            let isDuplicate = unique.contains { existing in
                jaccardSimilarity(existing.title, trend.title) > 0.5
            }
            if !isDuplicate {
                unique.append(trend)
            }
        }
        
        return unique
    }
    
    /// Jaccard-Ähnlichkeit zweier Strings basierend auf Wort-Sets.
    private static func jaccardSimilarity(_ a: String, _ b: String) -> Double {
        let setA = Set(a.lowercased().split(separator: " "))
        let setB = Set(b.lowercased().split(separator: " "))
        let intersection = setA.intersection(setB)
        let union = setA.union(setB)
        guard !union.isEmpty else { return 0 }
        return Double(intersection.count) / Double(union.count)
    }
}
