//
//  ExpenseRouter.swift
//  merlot_tracking_app
//

@MainActor
final class ExpenseRouter {
    var onRoute: ((ExpenseRoute) -> Void)?

    func logout() {
        onRoute?(.loggedOut)
    }
}

enum ExpenseRoute {
    case loggedOut
}
