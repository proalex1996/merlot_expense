//
//  AppCoordinator.swift
//  merlot_tracking_app
//

import Combine
import Domain

enum AppRoute: Equatable {
    case authentication
    case expenses
}

@MainActor
final class AppCoordinator: ObservableObject {
    @Published private(set) var route: AppRoute = .authentication
    @Published private(set) var expensePresenter: ExpensePresenter?

    let authPresenter: AuthPresenter

    private let container: AppContainer
    private var sessionTask: Task<Void, Never>?

    init(container: AppContainer) {
        self.container = container
        self.authPresenter = container.makeAuthPresenter()

        authPresenter.router.onRoute = { [weak self] route in
            guard let self else { return }
            switch route {
            case let .authenticated(user):
                startExpense(for: user)
            }
        }

        sessionTask = Task { [weak self] in
            guard let self else { return }
            await container.prepareForLaunch()
            guard let storedUser = try? await container.authRepository.currentUser() else { return }
            startExpense(for: storedUser)
        }
    }

    func startExpense(for user: AppUser) {
        let presenter = container.makeExpensePresenter(for: user)
        presenter.router.onRoute = { [weak self] route in
            guard let self else { return }
            switch route {
            case .loggedOut:
                logout()
            }
        }
        expensePresenter = presenter
        route = .expenses
    }

    private func logout() {
        sessionTask?.cancel()
        Task { [weak self] in
            guard let self else { return }
            try? await container.authRepository.logout()
            expensePresenter = nil
            route = .authentication
            authPresenter.reset()
        }
    }
}
