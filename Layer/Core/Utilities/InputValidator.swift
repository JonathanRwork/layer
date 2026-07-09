import Foundation
import UIKit

// MARK: - Validierungsfehler

enum ValidationError: LocalizedError {
    case invalidCoordinates
    case inputTooLong(field: String, maxLength: Int)
    case inputContainsInvalidCharacters(field: String)
    case imageTooLarge(maxMB: Double)
    case emptyInput(field: String)
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .invalidCoordinates:
            return "Ungültige Koordinaten."
        case .inputTooLong(let field, let maxLength):
            return "\(field) ist zu lang (max. \(maxLength) Zeichen)."
        case .inputContainsInvalidCharacters(let field):
            return "\(field) enthält ungültige Zeichen."
        case .imageTooLarge(let maxMB):
            return "Bild ist zu groß (max. \(Int(maxMB)) MB)."
        case .emptyInput(let field):
            return "\(field) darf nicht leer sein."
        case .invalidURL:
            return "Ungültige URL."
        }
    }
}

// MARK: - Eingabevalidierung

struct InputValidator {

    /// Prüft ob Latitude/Longitude in gültigen Bereichen liegen.
    static func validateCoordinates(lat: Double, lon: Double) throws {
        guard (-90...90).contains(lat), (-180...180).contains(lon) else {
            throw ValidationError.invalidCoordinates
        }
    }

    /// Bereinigt Text: Whitespace trimmen, Länge prüfen, Steuerzeichen entfernen.
    static func sanitizeText(_ input: String, maxLength: Int = 500, fieldName: String = "Eingabe") throws -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ValidationError.emptyInput(field: fieldName)
        }
        guard trimmed.count <= maxLength else {
            throw ValidationError.inputTooLong(field: fieldName, maxLength: maxLength)
        }
        // Steuerzeichen entfernen (Zeilenumbrüche beibehalten für Multiline)
        let cleaned = trimmed.unicodeScalars.filter { char in
            !CharacterSet.controlCharacters.subtracting(.newlines).contains(char)
        }
        return String(String.UnicodeScalarView(cleaned))
    }

    /// Prüft die Bildgröße (Standard-Maximum: 10 MB).
    static func validateImage(_ image: UIImage, maxSizeMB: Double = 10.0) throws {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return }
        let sizeMB = Double(data.count) / (1024 * 1024)
        guard sizeMB <= maxSizeMB else {
            throw ValidationError.imageTooLarge(maxMB: maxSizeMB)
        }
    }

    /// Prüft Stadtnamen: nur Buchstaben, Leerzeichen, Bindestriche, Punkte.
    static func validateCityName(_ name: String) throws -> String {
        let sanitized = try sanitizeText(name, maxLength: 100, fieldName: "Stadtname")
        let allowed = CharacterSet.letters
            .union(.whitespaces)
            .union(CharacterSet(charactersIn: "-.'äöüÄÖÜß"))
        guard sanitized.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            throw ValidationError.inputContainsInvalidCharacters(field: "Stadtname")
        }
        return sanitized
    }

    /// Prüft Kleidungsnamen (max. 200 Zeichen).
    static func validateClothingName(_ name: String) throws -> String {
        return try sanitizeText(name, maxLength: 200, fieldName: "Kleidungsname")
    }

    /// Prüft ob ein URL-String eine gültige HTTPS-URL ist.
    static func validateURL(_ urlString: String) throws -> URL {
        guard let url = URL(string: urlString), url.scheme == "https" else {
            throw ValidationError.invalidURL
        }
        return url
    }
}
