//
//  SaveExpenseUseCaseImpl.swift
//  merlot_tracking_app
//

import Foundation

public struct DefaultSaveExpenseUseCase: SaveExpenseUseCase {
    private let repository: ExpenseRepository

    public init(repository: ExpenseRepository) {
        self.repository = repository
    }

    public func execute(_ draft: ExpenseDraft, for user: AppUser) async throws -> Expense {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw ExpenseValidationError.emptyTitle }
        guard title.count <= 80 else { throw ExpenseValidationError.titleTooLong }
        guard draft.amount > .zero else { throw ExpenseValidationError.invalidAmount }
        guard draft.date <= Date() else { throw ExpenseValidationError.dateInFuture }
        guard let category = draft.category else { throw ExpenseValidationError.missingCategory }
        guard draft.location.count <= 120 else { throw ExpenseValidationError.locationTooLong }
        guard draft.notes.count <= 500 else { throw ExpenseValidationError.notesTooLong }

        var amount = draft.amount
        var wholeAmount = Decimal.zero
        NSDecimalRound(&wholeAmount, &amount, 0, .down)
        if draft.amount != wholeAmount {
            guard let id = draft.id,
                  try await repository.fetch(for: user).contains(where: { $0.id == id && $0.amount == draft.amount }) else {
                throw ExpenseValidationError.invalidAmount
            }
        }

        let expense = Expense(
            id: draft.id ?? UUID(),
            title: title,
            date: draft.date,
            amount: draft.amount,
            category: category,
            location: draft.location.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        try await repository.save(expense, for: user)
        return expense
    }
}
