//
//  merlot_tracking_appApp.swift
//  merlot_tracking_app
//
//  Created by Tinh on 1/12/26.
//

import SwiftUI

@main
struct merlot_tracking_appApp: App {
    private let appContainer = AppContainer()

    var body: some Scene {
        WindowGroup {
            AppRootView(container: appContainer)
        }
    }
}
