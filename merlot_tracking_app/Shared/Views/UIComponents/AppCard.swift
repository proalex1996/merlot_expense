//
//  AppCard.swift
//  merlot_tracking_app
//

import SwiftUI

struct AppCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    init(
        padding: CGFloat = 20,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.neutralWhite, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.neutralGrayLight.opacity(0.7), lineWidth: 1)
            }
            .shadow(color: AppColors.toastShadow, radius: 20, y: 8)
    }
}
