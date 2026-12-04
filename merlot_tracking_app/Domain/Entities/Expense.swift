//
//  Expense.swift
//  merlot_tracking_app
//

import Foundation

public struct Expense: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let date: Date
    public let amount: Decimal
    public let category: ExpenseCategory
    public let location: String
    public let notes: String

    public init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        amount: Decimal,
        category: ExpenseCategory,
        location: String,
        notes: String
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.amount = amount
        self.category = category
        self.location = location
        self.notes = notes
    }
}

