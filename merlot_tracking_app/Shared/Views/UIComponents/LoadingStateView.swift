//
//  LoadingStateView.swift
//  merlot_tracking_app
//

import SwiftUI

struct LoadingStateView: View {
    let message: String

    var body: some View {
        ProgressView {
            Text(message)
        }
        .tint(AppColors.primary)
        .foregroundStyle(AppColors.neutralContent)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
