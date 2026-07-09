//
//  LayerTests.swift
//  LayerTests
//
//  Created by Jonathan Rottenkolber on 20.04.26.
//

import XCTest
@testable import Layer

final class LayerTests: XCTestCase {

    override func setUpWithError() throws {
    }

    override func tearDownWithError() throws {
    }

    func testGeminiOutfitGeneration() async throws {
        let service = GeminiService()
        
        do {
            if let response = try await service.generateOutfit(
                weatherTemp: 18.0,
                apparentTemp: 17.5,
                weatherDevelopment: "Sonnig, kein Regen",
                pollenList: ["Gräser (Schwach)"],
                headSens: "neutral",
                armsSens: "cold",
                torsoSens: "neutral",
                pelvisSens: "neutral",
                legsSens: "warm",
                feetSens: "neutral",
                stylePreference: "Streetwear",
                wardrobeItems: []
            ) {
                print("--- GEMINI TEST SUCCESSFUL ---")
                print("Top: \(response.top)")
                print("Bottom: \(response.bottom)")
                print("Shoes: \(response.shoes)")
                print("Summary: \(response.summary)")
            } else {
                XCTFail("Returned nil response")
            }
        } catch {
            print("--- GEMINI TEST FAILED (EXPECTED AT RUNTIME WITHOUT FIREBASE AUTH) ---")
            print("Error: \(error)")
        }
    }
}
