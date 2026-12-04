//
//  CategoryRepository.swift
//  merlot_tracking_app
//

import Foundation

public protocol CategoryRepository: Sendable {
    func fetch(for user: AppUser) async throws -> [ExpenseCategory]
    func create(_ category: ExpenseCategory, for user: AppUser) async throws
    func rename(id: UUID, name: String, for user: AppUser) async throws -> ExpenseCategory
    func delete(id: UUID, for user: AppUser) async throws
}
