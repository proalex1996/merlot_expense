//
//  SaveExpenseUseCase.swift
//  merlot_tracking_app
//

import Foundation

public protocol SaveExpenseUseCase: Sendable {
    func execute(_ draft: ExpenseDraft, for user: AppUser) async throws -> Expense
}

