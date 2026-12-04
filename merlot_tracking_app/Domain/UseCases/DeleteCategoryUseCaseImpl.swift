import Foundation

public struct DefaultDeleteCategoryUseCase: DeleteCategoryUseCase {
    private let repository: CategoryRepository
    private let expenseRepository: ExpenseRepository

    public init(repository: CategoryRepository, expenseRepository: ExpenseRepository) {
        self.repository = repository
        self.expenseRepository = expenseRepository
    }

    public func execute(id: UUID, for user: AppUser) async throws {
        let categories = try await repository.fetch(for: user)
        guard let category = categories.first(where: { $0.id == id }) else {
            throw CategoryValidationError.notFound
        }
        guard category.isCustom else { throw CategoryValidationError.protectedCategory }

        let expenses = try await expenseRepository.fetch(for: user)
        guard !expenses.contains(where: { $0.category.id == id }) else {
            throw CategoryValidationError.inUse
        }

        try await repository.delete(id: id, for: user)
    }
}
