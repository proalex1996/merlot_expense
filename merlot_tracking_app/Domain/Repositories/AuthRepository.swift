//
//  AuthRepository.swift
//  merlot_tracking_app
//

public protocol AuthRepository: Sendable {
    func register(email: String, password: String, displayName: String) async throws -> AppUser
    func login(email: String, password: String) async throws -> AppUser
    func logout() async throws
    func currentUser() async throws -> AppUser?
}
