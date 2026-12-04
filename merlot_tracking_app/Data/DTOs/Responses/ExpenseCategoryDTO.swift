import Foundation

public struct ExpenseCategoryDTO: Codable, Sendable {
    public let id: UUID
    public let name: String
    public let isCustom: Bool
}
