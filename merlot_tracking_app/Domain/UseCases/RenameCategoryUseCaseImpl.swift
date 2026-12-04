import Foundation

public struct DefaultRenameCategoryUseCase: RenameCategoryUseCase {
    private let repository: CategoryRepository

    public init(repository: CategoryRepository) {
        self.repository = repository
    }

    public func execute(id: UUID, name: String, for user: AppUser) async throws -> ExpenseCategory {
        let trimmedName = try ExpenseCategory.validatedName(name)
        return try await repository.rename(id: id, name: trimmedName, for: user)
    }
}
