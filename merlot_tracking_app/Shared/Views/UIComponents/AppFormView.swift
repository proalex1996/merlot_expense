//
//  AppFormView.swift
//  merlot_tracking_app
//

import SwiftUI

struct AppFormView<Content: View>: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let cancelTitle: String
    let saveTitle: String
    let onSave: () -> Void
    private let content: Content

    init(
        title: String,
        cancelTitle: String,
        saveTitle: String,
        onSave: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.cancelTitle = cancelTitle
        self.saveTitle = saveTitle
        self.onSave = onSave
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form {
                content
            }
            .scrollContentBackground(.hidden)
            .background(AppColors.neutralBackground)
            .tint(AppColors.primary)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle) {
                        dismiss()
                    }
                    .foregroundStyle(AppColors.neutralGray)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(saveTitle, action: onSave)
                        .accessibilityIdentifier("form.save")
                       
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(24)
        .presentationBackground(.white)
    }
}
