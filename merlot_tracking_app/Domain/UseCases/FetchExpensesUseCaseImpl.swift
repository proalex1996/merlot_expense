//
//  FetchExpensesUseCaseImpl.swift
//  merlot_tracking_app
//

public struct DefaultFetchExpensesUseCase: FetchExpensesUseCase {
    private let repository: ExpenseRepository

    public init(repository: ExpenseRepository) {
        self.repository = repository
    }

    public func execute(for user: AppUser) async throws -> [Expense] {
        try await repository.fetch(for: user)
    }
}
