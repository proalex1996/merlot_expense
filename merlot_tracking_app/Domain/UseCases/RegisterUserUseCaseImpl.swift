//
//  RegisterUserUseCaseImpl.swift
//  merlot_tracking_app
//

public struct DefaultRegisterUserUseCase: RegisterUserUseCase {
    private let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(email: String, password: String, displayName: String) async throws -> AppUser {
        try await repository.register(email: email, password: password, displayName: displayName)
    }
}
