import SwiftUI

struct AppTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(.system(size: 16, weight: .regular))
            .foregroundStyle(AppColors.neutralDark)
            .tint(AppColors.primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .background(AppColors.neutralBackground)
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.neutralGrayLight, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
