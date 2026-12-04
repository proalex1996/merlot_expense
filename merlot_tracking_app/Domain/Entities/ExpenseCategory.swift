//
//  ExpenseCategory.swift
//  merlot_tracking_app
//

import Foundation

public struct ExpenseCategory: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let isCustom: Bool

    public init(id: UUID = UUID(), name: String, isCustom: Bool = false) {
        self.id = id
        self.name = name
        self.isCustom = isCustom
    }

    public var kind: ExpenseCategoryKind {
        ExpenseCategoryKind(
            rawValue: name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        ) ?? .other
    }

    public func hasName(_ name: String) -> Bool {
        self.name.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
    }

    public static func validatedName(_ name: String) throws -> String {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw CategoryValidationError.emptyName }
        guard trimmedName.count <= 30 else { throw CategoryValidationError.nameTooLong }
        return trimmedName
    }

    public static let defaults: [ExpenseCategory] = [
        ExpenseCategory(name: "Food"),
        ExpenseCategory(name: "Transportation"),
        ExpenseCategory(name: "Entertainment"),
        ExpenseCategory(name: "Utilities"),
        ExpenseCategory(name: "Shopping"),
        ExpenseCategory(name: "Other")
    ]
}
