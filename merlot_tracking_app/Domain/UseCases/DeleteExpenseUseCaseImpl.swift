//
//  DeleteExpenseUseCaseImpl.swift
//  merlot_tracking_app
//

import Foundation

public struct DefaultDeleteExpenseUseCase: DeleteExpenseUseCase {
    private let repository: ExpenseRepository

    public init(repository: ExpenseRepository) {
        self.repository = repository
    }

    public func execute(id: UUID, for user: AppUser) async throws {
        try await repository.delete(id: id, for: user)
    }
}
