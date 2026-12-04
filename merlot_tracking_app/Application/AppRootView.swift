//
//  AppRootView.swift
//  merlot_tracking_app
//

import SwiftUI

struct AppRootView: View {
    @StateObject private var coordinator: AppCoordinator

    init(container: AppContainer) {
        _coordinator = StateObject(wrappedValue: AppCoordinator(container: container))
    }

    var body: some View {
        Group {
            if coordinator.route == .expenses, let expensePresenter = coordinator.expensePresenter {
                ExpenseView(presenter: expensePresenter)
            } else {
                AuthView(presenter: coordinator.authPresenter)
            }
        }
    }
}
