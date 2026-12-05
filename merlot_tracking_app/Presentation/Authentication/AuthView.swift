import SwiftUI

struct AuthView: View {
    @StateObject private var presenter: AuthPresenter
    @FocusState private var nameIsFocused: Bool
    @FocusState private var emailIsFocused: Bool
    @FocusState private var passwordIsFocused: Bool
    @State private var isPasswordVisible = false
    @State private var informationMessage: String?

    init(presenter: AuthPresenter) {
        _presenter = StateObject(wrappedValue: presenter)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    brandHeader
                        .padding(.top, 32)

                    VStack(spacing: 16) {
                        if presenter.mode == .register {
                            AuthInputField(leadingIcon: MerlotTrackingAppAsset.icProfile, isFocused: nameIsFocused) {
                                TextField(MerlotTrackingAppStrings.Auth.namePlaceholder, text: $presenter.displayName)
                                    .textContentType(.name)
                                    .textInputAutocapitalization(.words)
                                    .autocorrectionDisabled()
                                    .focused($nameIsFocused)
                                    .accessibilityIdentifier("auth.name")
                            }
                        }

                        AuthInputField(leadingIcon: MerlotTrackingAppAsset.icProfile, isFocused: emailIsFocused) {
                            TextField(MerlotTrackingAppStrings.Auth.emailPlaceholder, text: $presenter.email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($emailIsFocused)
                                .accessibilityIdentifier("auth.email")
                        }

                        AuthInputField(
                            leadingIcon: MerlotTrackingAppAsset.icLock,
                            trailingIcon: isPasswordVisible ? MerlotTrackingAppAsset.icEyeHidden : MerlotTrackingAppAsset.icEye,
                            isFocused: passwordIsFocused,
                            trailingAction: { isPasswordVisible.toggle() }
                        ) {
                            Group {
                                if isPasswordVisible {
                                    TextField(MerlotTrackingAppStrings.Auth.passwordPlaceholder, text: $presenter.password)
                                } else {
                                    SecureField(MerlotTrackingAppStrings.Auth.passwordPlaceholder, text: $presenter.password)
                                }
                            }
                            .textContentType(presenter.mode == .login ? .password : .newPassword)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .onSubmit { passwordIsFocused = false }
                            .focused($passwordIsFocused)
                            .accessibilityIdentifier("auth.password")
                        }
                    }
                    .padding(.top, 48)

                    if let errorMessage = presenter.errorMessage {
                        InlineErrorView(message: errorMessage)
                            .padding(.top, 12)
                    }

                    Button {
                        passwordIsFocused = false
                        emailIsFocused = false
                        presenter.submit()
                    } label: {
                        Group {
                            if presenter.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Text(presenter.mode == .login ? MerlotTrackingAppStrings.Auth.signIn : MerlotTrackingAppStrings.Auth.createAccount)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AppButtonStyle(variant: .fill, size: .large))
                    .accessibilityIdentifier("auth.submit")
                    .disabled(presenter.isLoading)
                    .padding(.top, 20)
                    
                    accountModeLink
                        .padding(.top, presenter.mode == .login ? 20 : 28)
                        .padding(.bottom, 24)
                }
                .frame(maxWidth: 420)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
            }
            .background(AppColors.neutralWhite)
            .scrollDismissesKeyboard(.interactively)
            .toolbar(.hidden, for: .navigationBar)
            .alert(MerlotTrackingAppStrings.Auth.unavailableTitle, isPresented: informationBinding) {
                Button(MerlotTrackingAppStrings.Common.ok, role: .cancel) { informationMessage = nil }
            } message: {
                Text(informationMessage ?? "")
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 12) {
            MerlotTrackingAppAsset.brandLogo.swiftUIImage
                .resizable()
                .scaledToFit()
                .frame(width: 54, height: 58)
                .accessibilityHidden(true)

            Text(MerlotTrackingAppStrings.App.title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(AppColors.neutralContent)
                .accessibilityIdentifier("auth.title")
        }
        .frame(maxWidth: .infinity)
    }

    private var accountModeLink: some View {
        HStack(spacing: 4) {
            Text(presenter.mode == .login ? MerlotTrackingAppStrings.Auth.loginPrompt : MerlotTrackingAppStrings.Auth.registerPrompt)
                .foregroundStyle(AppColors.neutralContent)
            Button(presenter.mode == .login ? MerlotTrackingAppStrings.Auth.createAccount : MerlotTrackingAppStrings.Auth.signIn) {
                presenter.toggleMode()
            }
            .foregroundStyle(AppColors.primary)
            .disabled(presenter.isLoading)
            .accessibilityIdentifier("auth.modeToggle")
        }
        .font(.system(size: 12))
        .multilineTextAlignment(.center)
    }

    private var informationBinding: Binding<Bool> {
        Binding(
            get: { informationMessage != nil },
            set: { if !$0 { informationMessage = nil } }
        )
    }
}
