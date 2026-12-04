//
//  LoginUserUseCaseImpl.swift
//  merlot_tracking_app
//

public struct DefaultLoginUserUseCase: LoginUserUseCase {
    private let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(email: String, password: String) async throws -> AppUser {
        try await repository.login(email: email, password: password)
    }
}
