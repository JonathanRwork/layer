import Foundation

// MARK: - AI Model Configurations
struct AIModelConfig {
    struct Gemini {
        nonisolated static let visionModel = "openrouter/free"
        nonisolated static let outfitModel = "nvidia/nemotron-3-nano-30b-a3b:free"
    }
}
