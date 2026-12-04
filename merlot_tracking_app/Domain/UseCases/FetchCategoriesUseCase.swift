//
//  FetchCategoriesUseCase.swift
//  merlot_tracking_app
//

public protocol FetchCategoriesUseCase: Sendable {
    func execute(for user: AppUser) async throws -> [ExpenseCategory]
}

