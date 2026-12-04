import SwiftUI

enum AppColors {
    static let primary = Color(hex: 0x0E33F3)
    static let primaryLight = Color(hex: 0x2BB0ED)
    static let primaryDark = Color(hex: 0x0B69A3)

    static let greenDark = Color(hex: 0x014D40)
    static let greenLight = Color(hex: 0x9BF9D3)
    static let blueLight = Color(hex: 0xD1F4FF)
    static let yellowLight = Color(hex: 0xFCE588)
    static let redLight = Color(hex: 0xFFD7D7)
    static let orangeLight = Color(hex: 0xFDE1CE)
    static let brandDark = Color(hex: 0x395EEC)
    static let redDark = Color(hex: 0xAB091E)
    static let brown = Color(hex: 0xB16F05)

    static let neutralDark = Color(hex: 0x1F2933)
    static let neutralContent = Color(hex: 0x242D35)
    static let neutralDarkSecondary = Color(hex: 0x323F4B)
    static let neutralGray = Color(hex: 0x6B7580)
    static let neutralGraySecondary = Color(hex: 0x9FA8B1)
    static let neutralGrayLight = Color(hex: 0xDCDFE3)
    static let neutralBackground = Color(hex: 0xFAFAFB)
    static let neutralInputBackground = Color(hex: 0xF5F6F7)
    static let neutralWhite = Color.white

    static let systemRed = Color(hex: 0xEF4E4E)
    static let systemYellow = Color(hex: 0xFBBE4A)
    static let systemGreen = Color(hex: 0x3EBD93)
    static let systemBlue = Color(hex: 0x37ABFF)
    static let googleBlue = Color(hex: 0x4285F4)

    static let gradientBrand = LinearGradient(
        colors: [Color(hex: 0x2F51FF), primary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let buttonShadow = Color(hex: 0x1D41F9).opacity(0.12)
    static let toastShadow = Color(hex: 0x1D3A58).opacity(0.12)
}

private extension Color {
    init(hex: UInt, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
