import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var privyManager: PrivyManager

    enum LoginMode {
        case picker
        case email
    }

    @State private var mode: LoginMode = .picker
    @State private var email = ""
    @State private var otpCode = ""
    @State private var codeSent = false
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            content
            Spacer()
            footer
        }
        .padding(.horizontal, 32)
        .background(BulkieColors.background)
    }

    // MARK: - Content

    private var content: some View {
        VStack(spacing: 28) {
            branding

            switch mode {
            case .picker:
                methodPicker
            case .email:
                if !codeSent {
                    emailStep
                } else {
                    otpStep
                }
            }

            if let error = errorMessage {
                Text(error)
                    .font(BulkieFonts.secondary(12))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Branding

    private var branding: some View {
        VStack(spacing: 8) {
            Text("bulkie")
                .font(BulkieFonts.heading(34))
                .foregroundStyle(BulkieColors.textPrimary)

            Text("Sign in to start playing")
                .font(BulkieFonts.secondary(17))
                .foregroundStyle(BulkieColors.textSecondary)
        }
    }

    // MARK: - Method Picker

    private var methodPicker: some View {
        VStack(spacing: 12) {
            Button {
                loginWithPasskey()
            } label: {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "person.badge.key.fill")
                        Text("Continue with Passkey")
                    }
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isLoading)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    mode = .email
                    errorMessage = nil
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "envelope.fill")
                    Text("Continue with Email")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isLoading)
        }
    }

    // MARK: - Email Step

    private var emailStep: some View {
        VStack(spacing: 16) {
            TextField("Email address", text: $email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(16)
                .background(BulkieColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                sendCode()
            } label: {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Send code")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(email.isEmpty || isLoading)

            Button("Back") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    mode = .picker
                    errorMessage = nil
                }
            }
            .font(BulkieFonts.body(15))
            .foregroundStyle(BulkieColors.primaryAccent)
        }
    }

    // MARK: - OTP Step

    private var otpStep: some View {
        VStack(spacing: 16) {
            Text("Enter the code sent to \(email)")
                .font(BulkieFonts.secondary(15))
                .foregroundStyle(BulkieColors.textSecondary)
                .multilineTextAlignment(.center)

            TextField("Verification code", text: $otpCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .multilineTextAlignment(.center)
                .font(BulkieFonts.mono(22))
                .padding(16)
                .background(BulkieColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                verifyCode()
            } label: {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Verify")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(otpCode.isEmpty || isLoading)

            Button("Use a different email") {
                codeSent = false
                otpCode = ""
                errorMessage = nil
            }
            .font(BulkieFonts.body(15))
            .foregroundStyle(BulkieColors.primaryAccent)
        }
    }

    // MARK: - Footer

    private var footer: some View {
        Text("By continuing, you agree to the terms of service.")
            .font(BulkieFonts.secondary(12))
            .foregroundStyle(BulkieColors.textSecondary.opacity(0.6))
            .multilineTextAlignment(.center)
            .padding(.bottom, 24)
    }

    // MARK: - Actions

    private func loginWithPasskey() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await privyManager.loginWithPasskey()
                await privyManager.runPostLoginBootstrap()
            } catch {
                errorMessage = "Passkey authentication failed. Try email instead."
            }
            isLoading = false
        }
    }

    private func sendCode() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await privyManager.sendEmailCode(to: email)
                codeSent = true
            } catch {
                errorMessage = "Could not send code. Check your email and try again."
            }
            isLoading = false
        }
    }

    private func verifyCode() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await privyManager.loginWithCode(otpCode, sentTo: email)
                await privyManager.runPostLoginBootstrap()
            } catch {
                errorMessage = "Invalid code. Please try again."
            }
            isLoading = false
        }
    }
}
