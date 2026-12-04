//
//  ExpenseRepository.swift
//  merlot_tracking_app
//

import Foundation

public protocol ExpenseRepository: Sendable {
    func fetch(for user: AppUser) async throws -> [Expense]
    func save(_ expense: Expense, for user: AppUser) async throws
    func delete(id: UUID, for user: AppUser) async throws
}
