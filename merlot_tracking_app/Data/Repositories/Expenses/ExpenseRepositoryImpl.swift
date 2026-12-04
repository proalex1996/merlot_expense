//
//  ExpenseRepositoryImpl.swift
//  merlot_tracking_app
//

import Foundation
import Domain

public actor ExpenseRepositoryImpl: ExpenseRepository {
    private let dataSource: ExpenseLocalDataSource

    public init(dataSource: ExpenseLocalDataSource = UserDefaultsExpenseDataSource()) {
        self.dataSource = dataSource
    }

    public func fetch(for user: AppUser) async throws -> [Expense] {
        try await dataSource.fetch(for: user).map(ExpenseMapper.toEntity)
    }

    public func save(_ expense: Expense, for user: AppUser) async throws {
        var expenses = try await fetch(for: user)
        if let index = expenses.firstIndex(where: { $0.id == expense.id }) {
            expenses[index] = expense
        } else {
            expenses.append(expense)
        }
        try await dataSource.save(expenses.map(ExpenseMapper.toDTO), for: user)
    }

    public func delete(id: UUID, for user: AppUser) async throws {
        let expenses = try await fetch(for: user).filter { $0.id != id }
        try await dataSource.save(expenses.map(ExpenseMapper.toDTO), for: user)
    }
}
