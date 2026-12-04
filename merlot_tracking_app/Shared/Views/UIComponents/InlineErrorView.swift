//
//  InlineErrorView.swift
//  merlot_tracking_app
//

import SwiftUI

struct InlineErrorView: View {
    let message: String

    var body: some View {
        AppToastView(kind: .danger, title: nil, message: message, onDismiss: nil)
    }
}
