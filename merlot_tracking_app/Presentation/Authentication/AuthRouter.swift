//
//  AuthRouter.swift
//  merlot_tracking_app
//

import Domain

@MainActor
final class AuthRouter {
    var onRoute: ((AuthRoute) -> Void)?

    func showAuthenticated(user: AppUser) {
        onRoute?(.authenticated(user))
    }
}
