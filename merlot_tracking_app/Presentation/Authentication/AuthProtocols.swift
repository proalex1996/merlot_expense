//
//  AuthProtocols.swift
//  merlot_tracking_app
//

import Domain

@MainActor
protocol AuthInteractorOutput: AnyObject {
    func interactorDidStartLoading()
    func interactor(_ interactor: AuthInteractor, didAuthenticate user: AppUser)
    func interactor(_ interactor: AuthInteractor, didFail error: Error)
}

enum AuthMode: String, CaseIterable {
    case login
    case register

    var title: String {
        switch self {
        case .login: MerlotTrackingAppStrings.Auth.signIn
        case .register: MerlotTrackingAppStrings.Auth.createAccount
        }
    }
}

enum AuthViewState: Equatable {
    case idle
    case loading
    case failed(String)
}

enum AuthRoute {
    case authenticated(AppUser)
}
