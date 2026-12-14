import SwiftUI

struct RegisterScreen: View {
    @Bindable var viewModel: RegisterViewModel
    var onRegistered: (String) -> Void

    var body: some View {
        VStack(spacing: 24) {
            header
            fields
            errorText
            registerButton
        }
        .padding(.horizontal, 24)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Create your account")
                .font(.largeTitle.bold())
                .foregroundStyle(.textPrimary)
            Text("Set a password to finish setting up your account.")
                .font(.subheadline)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var fields: some View {
        VStack(spacing: 12) {
            EmailField(email: $viewModel.email, invalidEmail: viewModel.showEmailError)
            PasswordField(password: $viewModel.password)
            PasswordField(password: $viewModel.confirmPassword, title: "Confirm password")

            if viewModel.showPasswordMismatch {
                Text("Passwords don't match")
                    .font(.caption2)
                    .foregroundStyle(.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            }
        }
    }

    @ViewBuilder
    private var errorText: some View {
        if let message = viewModel.errorMessage {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.danger)
                .multilineTextAlignment(.center)
        }
    }

    private var registerButton: some View {
        Button("Register") {
            Task {
                if await viewModel.register() {
                    onRegistered(viewModel.email)
                }
            }
        }
        .buttonStyle(.primary(isLoading: viewModel.loading))
        .disabled(!viewModel.canSubmit)
    }
}
