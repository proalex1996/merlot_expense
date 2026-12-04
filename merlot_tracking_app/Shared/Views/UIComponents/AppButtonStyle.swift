import SwiftUI

enum AppButtonVariant {
    case fill
    case ghost
    case nude
    case dangerous
}

enum AppButtonSize {
    case large
    case medium
    case small

    var height: CGFloat {
        switch self {
        case .large: 48
        case .medium: 40
        case .small: 32
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .large, .medium: 20
        case .small: 12
        }
    }

    var font: Font {
        switch self {
        case .large, .medium: .system(size: 16, weight: .semibold)
        case .small: .system(size: 14, weight: .semibold)
        }
    }
}

struct AppButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    let variant: AppButtonVariant
    let size: AppButtonSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size.font)
            .textCase(.uppercase)
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity, minHeight: size.height)
            .padding(.horizontal, size.horizontalPadding)
            .background(background(configuration: configuration))
            .overlay(border)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(
                color: variant == .fill ? AppColors.buttonShadow : .clear,
                radius: 12,
                y: 12
            )
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.84 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        switch variant {
        case .fill, .dangerous: .white
        case .ghost, .nude: AppColors.primary
        }
    }

    @ViewBuilder
    private func background(configuration: Configuration) -> some View {
        switch variant {
        case .fill:
            AppColors.gradientBrand
        case .dangerous:
            AppColors.systemRed
        case .ghost, .nude:
            Color.clear
        }
    }

    @ViewBuilder
    private var border: some View {
        switch variant {
        case .ghost:
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppColors.primary, lineWidth: 0.5)
        default:
            EmptyView()
        }
    }
}

struct AppCircleButtonStyle: ButtonStyle {
    let size: AppButtonSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 24, weight: .regular))
            .foregroundStyle(.white)
            .frame(width: size.height, height: size.height)
            .background(AppColors.gradientBrand, in: Circle())
            .opacity(configuration.isPressed ? 0.84 : 1)
    }
}
