import Foundation

public struct ExpenseDTO: Codable, Sendable {
    public let id: UUID
    public let title: String
    public let date: Date
    public let amount: Decimal
    public let category: ExpenseCategoryDTO
    public let location: String
    public let notes: String
}
