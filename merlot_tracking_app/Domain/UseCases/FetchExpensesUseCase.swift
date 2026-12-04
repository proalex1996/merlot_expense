//
//  FetchExpensesUseCase.swift
//  merlot_tracking_app
//

public protocol FetchExpensesUseCase: Sendable {
    func execute(for user: AppUser) async throws -> [Expense]
}

