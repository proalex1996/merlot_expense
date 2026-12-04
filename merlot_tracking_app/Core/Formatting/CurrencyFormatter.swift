//
//  CurrencyFormatter.swift
//  merlot_tracking_app
//

import Foundation

enum CurrencyFormatter {
    static func string(from decimal: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        return formatter.string(from: decimal as NSDecimalNumber) ?? NSDecimalNumber(decimal: decimal).stringValue
    }

    static func amount(from input: String) -> Decimal? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let digits = normalizedDigits(from: trimmed) else { return nil }
        guard !digits.isEmpty,
              let amount = Decimal(string: digits, locale: Locale(identifier: "en_US_POSIX")),
              NSDecimalNumber(decimal: amount).stringValue == digits else { return nil }
        return amount
    }

    /// Formats the amount while it is being edited. The text field stores only
    /// a grouped numeric string (for example, `125.000`), while persistence
    /// still receives a Decimal.
    static func editingString(from input: String) -> String {
        let digits = input.unicodeScalars
            .filter { (48...57).contains($0.value) }
            .map(String.init)
            .joined()
            .drop(while: { $0 == "0" })

        guard !digits.isEmpty else { return "" }

        let characters = Array(digits)
        var result = ""
        result.reserveCapacity(characters.count + characters.count / 3)
        for (index, character) in characters.enumerated() {
            if index > 0, (characters.count - index).isMultiple(of: 3) {
                result.append(".")
            }
            result.append(character)
        }
        return result
    }

    private static func normalizedDigits(from input: String) -> String? {
        guard !input.isEmpty else { return nil }

        if input.unicodeScalars.allSatisfy({ (48...57).contains($0.value) }) {
            return String(input.drop(while: { $0 == "0" }))
        }

        let separator = input.contains(".") ? "." : input.contains(",") ? "," : nil
        guard let separator else { return nil }
        let parts = input.split(separator: Character(separator), omittingEmptySubsequences: false)
        guard parts.count > 1,
              parts[0].count >= 1, parts[0].count <= 3,
              parts.dropFirst().allSatisfy({ $0.count == 3 }),
              parts.allSatisfy({ $0.unicodeScalars.allSatisfy { (48...57).contains($0.value) } }) else {
            return nil
        }

        let digits = parts.joined()
        return String(digits.drop(while: { $0 == "0" }))
    }
}
