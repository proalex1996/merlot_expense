import SwiftUI

struct AuthInputField<Content: View>: View {
    let leadingIcon: MerlotTrackingAppImages
    let trailingIcon: MerlotTrackingAppImages?
    let isFocused: Bool
    let trailingAction: (() -> Void)?
    private let content: Content

    init(
        leadingIcon: MerlotTrackingAppImages,
        trailingIcon: MerlotTrackingAppImages? = nil,
        isFocused: Bool = false,
        trailingAction: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.leadingIcon = leadingIcon
        self.trailingIcon = trailingIcon
        self.isFocused = isFocused
        self.trailingAction = trailingAction
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 8) {
            leadingIcon.swiftUIImage
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(AppColors.neutralContent)
                .frame(width: 20, height: 20)

            content
                .font(.system(size: 14))
                .foregroundStyle(AppColors.neutralContent)
                .tint(AppColors.primary)
                .textFieldStyle(.plain)
                .frame(maxWidth: .infinity, minHeight: 48)

            if let trailingIcon, let trailingAction {
                Button(action: trailingAction) {
                    trailingIcon.swiftUIImage
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(AppColors.neutralGraySecondary)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(AppColors.neutralInputBackground)
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isFocused ? AppColors.primaryLight : AppColors.neutralGrayLight, lineWidth: 1)
        }
        .shadow(color: isFocused ? AppColors.primary.opacity(0.12) : .clear, radius: 4)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
