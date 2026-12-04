//
//  DeleteExpenseUseCase.swift
//  merlot_tracking_app
//

import Foundation

public protocol DeleteExpenseUseCase: Sendable {
    func execute(id: UUID, for user: AppUser) async throws
}

