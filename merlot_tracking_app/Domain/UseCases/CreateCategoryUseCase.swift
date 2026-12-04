//
//  CreateCategoryUseCase.swift
//  merlot_tracking_app
//

public protocol CreateCategoryUseCase: Sendable {
    func execute(name: String, for user: AppUser) async throws -> ExpenseCategory
}

