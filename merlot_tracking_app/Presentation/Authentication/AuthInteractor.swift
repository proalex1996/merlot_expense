//
//  AuthInteractor.swift
//  merlot_tracking_app
//

import Domain

@MainActor
final class AuthInteractor {
    weak var output: AuthInteractorOutput?

    private let registerUser: RegisterUserUseCase
    private let loginUser: LoginUserUseCase
    private var task: Task<Void, Never>?

    init(
        registerUser: RegisterUserUseCase,
        loginUser: LoginUserUseCase
    ) {
        self.registerUser = registerUser
        self.loginUser = loginUser
    }

    func submit(mode: AuthMode, email: String, password: String, displayName: String) {
        output?.interactorDidStartLoading()

        task?.cancel()
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let user: AppUser
                switch mode {
                case .login:
                    user = try await loginUser.execute(email: email, password: password)
                case .register:
                    user = try await registerUser.execute(
                        email: email,
                        password: password,
                        displayName: displayName
                    )
                }
                guard !Task.isCancelled else { return }
                output?.interactor(self, didAuthenticate: user)
            } catch is CancellationError {
                return
            } catch {
                output?.interactor(self, didFail: error)
            }
        }
    }

}
