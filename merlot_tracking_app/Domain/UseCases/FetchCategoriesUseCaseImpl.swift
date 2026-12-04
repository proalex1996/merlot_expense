//
//  FetchCategoriesUseCaseImpl.swift
//  merlot_tracking_app
//

public struct DefaultFetchCategoriesUseCase: FetchCategoriesUseCase {
    private let repository: CategoryRepository

    public init(repository: CategoryRepository) {
        self.repository = repository
    }

    public func execute(for user: AppUser) async throws -> [ExpenseCategory] {
        try await repository.fetch(for: user)
    }
}
