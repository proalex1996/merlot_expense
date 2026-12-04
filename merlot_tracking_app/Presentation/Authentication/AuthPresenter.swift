//
//  AuthPresenter.swift
//  merlot_tracking_app
//

import Combine
import Foundation
import Domain

@MainActor
final class AuthPresenter: ObservableObject, AuthInteractorOutput {
    @Published var mode: AuthMode = .login
    @Published var email = ""
    @Published var password = ""
    @Published var displayName = ""
    @Published private(set) var state: AuthViewState = .idle

    let router: AuthRouter
    private let interactor: AuthInteractor

    init(interactor: AuthInteractor, router: AuthRouter) {
        self.interactor = interactor
        self.router = router
        interactor.output = self
    }

    var isLoading: Bool {
        state == .loading
    }

    var errorMessage: String? {
        guard case let .failed(message) = state else { return nil }
        return message
    }

    func submit() {
        interactor.submit(
            mode: mode,
            email: email,
            password: password,
            displayName: displayName
        )
    }

    func toggleMode() {
        mode = mode == .login ? .register : .login
        state = .idle
    }

    func reset() {
        email = ""
        password = ""
        displayName = ""
        mode = .login
        state = .idle
    }

    func interactorDidStartLoading() {
        state = .loading
    }

    func interactor(_ interactor: AuthInteractor, didAuthenticate user: AppUser) {
        state = .idle
        router.showAuthenticated(user: user)
    }

    func interactor(_ interactor: AuthInteractor, didFail error: Error) {
        state = .failed(error.localizedDescription)
    }
}
