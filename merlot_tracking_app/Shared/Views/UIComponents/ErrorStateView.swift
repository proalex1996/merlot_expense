//
//  ErrorStateView.swift
//  merlot_tracking_app
//

import SwiftUI

struct ErrorStateView: View {
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title)
            } icon: {
                MerlotTrackingAppAsset.icInfo.swiftUIImage
            }
        } description: {
            Text(message)
        } actions: {
            Button(actionTitle, action: action)
                .buttonStyle(AppButtonStyle(variant: .fill, size: .medium))
        }
    }
}
