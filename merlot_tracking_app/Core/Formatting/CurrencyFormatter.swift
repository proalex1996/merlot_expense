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
        guard trimmed.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }

        let digits = String(trimmed.drop(while: { $0 == "0" }))
        guard !digits.isEmpty,
              let amount = Decimal(string: digits, locale: Locale(identifier: "en_US_POSIX")),
              NSDecimalNumber(decimal: amount).stringValue == digits else { return nil }
        return amount
    }
}
