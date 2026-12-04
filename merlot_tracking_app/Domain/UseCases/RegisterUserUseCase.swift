//
//  RegisterUserUseCase.swift
//  merlot_tracking_app
//

public protocol RegisterUserUseCase: Sendable {
    func execute(email: String, password: String, displayName: String) async throws -> AppUser
}

