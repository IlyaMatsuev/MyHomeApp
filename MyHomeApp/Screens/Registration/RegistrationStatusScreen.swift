import SwiftUI

struct RegistrationStatusScreen: View {
    @Bindable var viewModel: RegistrationStatusViewModel
    let onDismiss: () -> Void
    let onRegister: () -> Void
    let onResubmit: (RegistrationRequest) -> Void

    @State private var isConfirmingCancel = false

    var body: some View {
        ScrollView {
            content
                .containerRelativeFrame(.vertical, alignment: .center)
        }
        .refreshable { await viewModel.refresh() }
        .confirmationDialog(
            "Cancel access request?",
            isPresented: $isConfirmingCancel,
            titleVisibility: .visible
        ) {
            Button("Cancel request", role: .destructive) {
                Task {
                    await viewModel.cancel()
                    onDismiss()
                }
            }
            Button("Keep request", role: .cancel) {}
        } message: {
            Text("Your request to join this Home will be withdrawn. You can request access again later.")
        }
    }

    @ViewBuilder
    private var content: some View {
        if let request = viewModel.request {
            VStack(spacing: 24) {
                Spacer()
                badge(for: request.status)
                details(for: request)
                errorText
                Spacer()
                actions(for: request)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
        }
    }

    private func badge(for status: RegistrationRequestStatus) -> some View {
        VStack(spacing: 12) {
            Image(systemName: status.icon)
                .font(.system(size: 56))
                .foregroundStyle(status.color)
            Text(status.label)
                .font(.title2.bold())
                .foregroundStyle(Color("TextPrimary"))
        }
    }

    private func details(for request: RegistrationRequest) -> some View {
        VStack(spacing: 8) {
            if request.status == .approved {
                roleTile(request.role)
                    .padding(.top, 4)
            }

            Text(request.email)
                .font(.footnote.monospaced())
                .foregroundStyle(Color("TextSecondary"))

            if let comment = request.requesterComment, !comment.isEmpty {
                Text(comment)
                    .font(.footnote.italic())
                    .foregroundStyle(Color("TextSecondary"))
                    .multilineTextAlignment(.center)
            }

            Text(request.status.explanation)
                .font(.subheadline)
                .foregroundStyle(Color("TextSecondary"))
                .multilineTextAlignment(.center)

            if request.blocked {
                Text("You've been blocked from submitting new requests for this email.")
                    .font(.footnote)
                    .foregroundStyle(Color("Danger"))
                    .multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder
    private var errorText: some View {
        if let message = viewModel.errorMessage {
            Text(message)
                .font(.footnote)
                .foregroundStyle(Color("Danger"))
                .multilineTextAlignment(.center)
        }
    }

    private func roleTile(_ role: UserRole) -> some View {
        Text(role.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(role.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(role.color.opacity(0.15))
            .clipShape(Capsule())
    }

    @ViewBuilder
    private func actions(for request: RegistrationRequest) -> some View {
        switch request.status {
        case .pending:
            cancelButton

        case .approved:
            createAccountButton

        case .rejected:
            if !request.blocked {
                resubmitButton(for: request)
            }

        case .cancelled:
            resubmitButton(for: request)
        }
    }

    private var cancelButton: some View {
        Button {
            isConfirmingCancel = true
        } label: {
            ZStack {
                Text("Cancel request")
                    .opacity(viewModel.cancelling ? 0 : 1)
                if viewModel.cancelling {
                    ProgressView().tint(Color("Danger"))
                }
            }
            .font(.headline)
            .foregroundStyle(Color("Danger"))
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color("BackgroundSecondary"))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .opacity(viewModel.cancelling ? 0.5 : 1)
        }
        .disabled(viewModel.cancelling)
    }

    private var createAccountButton: some View {
        Button(action: onRegister) {
            Text("Create an account")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color("AccentPrimary"))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func resubmitButton(for request: RegistrationRequest) -> some View {
        Button {
            onResubmit(request)
        } label: {
            Text("Resubmit")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color("AccentPrimary"))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
