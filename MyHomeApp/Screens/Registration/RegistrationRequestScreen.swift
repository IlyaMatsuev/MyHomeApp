import SwiftUI

struct RegistrationRequestScreen: View {
    @Bindable var viewModel: RegistrationRequestViewModel
    var onSubmitted: () -> Void
    var onAlreadyApproved: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            header
            fields
            errorText
            actions
        }
        .padding(.horizontal, 24)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            requestButton
            alreadyApprovedButton
        }
    }

    private var alreadyApprovedButton: some View {
        Button("Already approved", action: onAlreadyApproved)
            .buttonStyle(.secondary(tint: .accentPrimary))
    }

    private var fields: some View {
        VStack(spacing: 12) {
            EmailField(email: $viewModel.email, invalidEmail: viewModel.showEmailError)
            commentField
        }
    }

    private var commentField: some View {
        TextField("Comment (optional)", text: $viewModel.comment, axis: .vertical)
            .lineLimit(3...6)
            .padding()
            .background(.backgroundSecondary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Join this home")
                .font(.largeTitle.bold())
                .foregroundStyle(.textPrimary)
            Text("Enter your email and we'll send your request to the Home admin for approval")
                .font(.subheadline)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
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

    private var requestButton: some View {
        Button("Request access") {
            Task {
                if await viewModel.submit() {
                    onSubmitted()
                }
            }
        }
        .buttonStyle(.primary(isLoading: viewModel.loading))
        .disabled(!viewModel.canSubmit)
    }
}
