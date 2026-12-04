import SwiftUI

enum AppToastKind: Equatable {
    case success
    case danger
}

struct AppToastView: View {
    let kind: AppToastKind
    let title: String?
    let message: String
    let onDismiss: (() -> Void)?

    var body: some View {
        HStack(alignment: kind == .success && title != nil ? .top : .center, spacing: kind == .success && title != nil ? 12 : 8) {
            icon

            if kind == .success, let title {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundStyle(kind == .success ? .white : AppColors.systemRed)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let onDismiss, kind == .success {
                Button(action: onDismiss) {
                    MerlotTrackingAppAsset.icClose.swiftUIImage
                        .resizable()
                        .renderingMode(.template)
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(MerlotTrackingAppStrings.Common.dismissNotification)
            }
        }
        .padding(kind == .success && title != nil ? 16 : 8)
        .padding(.horizontal, kind == .success && title != nil ? 0 : 12)
        .frame(maxWidth: .infinity, minHeight: kind == .success && title != nil ? 72 : 40)
        .background(kind == .success ? AppColors.systemGreen : AppColors.redLight)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: AppColors.toastShadow, radius: kind == .success && title != nil ? 20 : 64, y: 8)
    }

    @ViewBuilder
    private var icon: some View {
        switch kind {
        case .success:
            MerlotTrackingAppAsset.icCheckGlyph.swiftUIImage
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
        case .danger:
            MerlotTrackingAppAsset.icWarningGlyph.swiftUIImage
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(AppColors.systemRed)
                .frame(width: 24, height: 24)
        }
    }
}
