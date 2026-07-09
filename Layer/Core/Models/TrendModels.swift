import Foundation

// MARK: - Fashion Trend Models

struct ExtractedKeyItem: Codable, Equatable, Hashable {
    let name: String
    let sourceUrl: String?
}

/// Zusammenfassung der aktuellen Fashion-Trends aus mehreren Quellen.
struct FashionTrendSummary: Codable, Equatable {
    let trends: [FashionTrend]
    let fetchedAt: Date
    let sourceCount: Int
    
    // Extracted Structured Trends (by AI)
    var trendColor: String?
    var trendColorHex: String?
    var trendColorSourceUrl: String?
    var extractedKeyItems: [ExtractedKeyItem]?
    
    /// Trend-Zusammenfassung als lesbarer String für den AI-Prompt.
    var promptDescription: String {
        guard !trends.isEmpty else { return "Keine aktuellen Trend-Daten verfügbar." }
        
        let trendLines = trends.prefix(8).enumerated().map { index, trend in
            let desc = trend.description.map { " – \($0)" } ?? ""
            let urlInfo = trend.url.map { " (Quelle URL: \($0))" } ?? ""
            return "  \(index + 1). \(trend.title)\(desc)\(urlInfo)"
        }
        return "Aktuelle Fashion-Trends (Quellen: \(sourceCount)):\n" + trendLines.joined(separator: "\n")
    }
    
    /// Cache-Dauer: 6 Stunden
    var isStale: Bool {
        Date().timeIntervalSince(fetchedAt) > 6 * 3600
    }
    
    static func empty() -> FashionTrendSummary {
        FashionTrendSummary(trends: [], fetchedAt: .distantPast, sourceCount: 0, trendColor: nil, trendColorHex: nil, trendColorSourceUrl: nil, extractedKeyItems: nil)
    }
}

/// Einzelner erkannter Trend.
struct FashionTrend: Codable, Equatable, Identifiable {
    var id: String { title }
    let title: String
    let description: String?
    let source: TrendSource
    let url: String?
    let publishedAt: Date?
}

/// Herkunft des Trends.
enum TrendSource: String, Codable {
    case newsAPI = "NewsAPI"
    case tavily = "Tavily"
}

// MARK: - NewsAPI Response Models

struct NewsAPIResponse: Codable {
    let status: String
    let totalResults: Int?
    let articles: [NewsAPIArticle]?
}

struct NewsAPIArticle: Codable {
    let title: String?
    let description: String?
    let url: String?
    let publishedAt: String?
    let source: NewsAPISource?
}

struct NewsAPISource: Codable {
    let name: String?
}

// MARK: - Tavily Response Models

struct TavilySearchResponse: Codable {
    let results: [TavilyResult]?
    let answer: String?
}

struct TavilyResult: Codable {
    let title: String?
    let content: String?
    let url: String?
    let score: Double?
}
