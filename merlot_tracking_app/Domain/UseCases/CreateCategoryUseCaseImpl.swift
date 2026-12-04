//
//  CreateCategoryUseCaseImpl.swift
//  merlot_tracking_app
//

public struct DefaultCreateCategoryUseCase: CreateCategoryUseCase {
    private let repository: CategoryRepository

    public init(repository: CategoryRepository) {
        self.repository = repository
    }

    public func execute(name: String, for user: AppUser) async throws -> ExpenseCategory {
        let trimmedName = try ExpenseCategory.validatedName(name)
        let existing = try await repository.fetch(for: user)
        guard !existing.contains(where: { $0.hasName(trimmedName) }) else {
            throw CategoryValidationError.duplicateName
        }
        let category = ExpenseCategory(name: trimmedName, isCustom: true)
        try await repository.create(category, for: user)
        return category
    }
}
