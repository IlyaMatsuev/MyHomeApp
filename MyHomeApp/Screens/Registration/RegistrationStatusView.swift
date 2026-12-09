import SwiftUI

struct RegistrationStatusView: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: RegistrationStatusViewModel?

    let onDismiss: () -> Void
    let onRegister: () -> Void
    let onResubmit: () -> Void

    var body: some View {
        ZStack {
            Color("BackgroundPrimary").ignoresSafeArea()

            if let viewModel {
                RegistrationStatusScreen(
                    viewModel: viewModel,
                    onDismiss: onDismiss,
                    onRegister: onRegister,
                    onResubmit: onResubmit
                )
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Access Request")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ServerSwitcherMenu()
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .task {
            if viewModel == nil {
                viewModel = container.buildRegistrationStatusViewModel()
            }
            // Refreshes on every appearance, not just the first, so the status is current after popping back to it.
            await viewModel?.refresh()
        }
    }
}

#Preview("Pending") {
    registrationStatusPreview(status: .pending)
}

#Preview("Approved") {
    registrationStatusPreview(status: .approved)
}

#Preview("Rejected") {
    registrationStatusPreview(status: .rejected)
}

@MainActor
private func registrationStatusPreview(status: RegistrationRequestStatus) -> some View {
    let request = RegistrationRequest(
        externalId: "abc",
        email: "new@home.dev",
        requesterComment: "Please let me in!",
        status: status,
        role: .resident,
        blocked: status == .rejected
    )
    let registrationService = MockRegistrationService(operationDelay: .zero, status: status)
    let server = Server(.http, "hub.local:8080", remote: false, label: "Home")
    let container = AppContainer.preview()
        .setRegistrationService(registrationService)
        .withRegistrationRequest(request)
        .withServers([server])
        .build()

    return NavigationStack {
        RegistrationStatusView(onDismiss: {}, onRegister: {}, onResubmit: {})
            .inject(container)
    }
}
