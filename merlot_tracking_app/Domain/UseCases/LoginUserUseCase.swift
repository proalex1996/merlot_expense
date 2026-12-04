//
//  LoginUserUseCase.swift
//  merlot_tracking_app
//

public protocol LoginUserUseCase: Sendable {
    func execute(email: String, password: String) async throws -> AppUser
}

