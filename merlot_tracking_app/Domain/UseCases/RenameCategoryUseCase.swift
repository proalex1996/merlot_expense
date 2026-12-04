import Foundation

public protocol RenameCategoryUseCase: Sendable {
    func execute(id: UUID, name: String, for user: AppUser) async throws -> ExpenseCategory
}
