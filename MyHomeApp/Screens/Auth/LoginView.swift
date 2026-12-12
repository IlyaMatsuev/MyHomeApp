import SwiftUI

struct LoginView: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: LoginViewModel?
    @State private var router = AuthRouter()

    var body: some View {
        NavigationStack(path: $router.path) {
            ZStack {
                Color("BackgroundPrimary").ignoresSafeArea()

                if let viewModel {
                    LoginScreen(
                        viewModel: viewModel,
                        hasPendingRequest: container.registrationStore.hasPendingRequest,
                        onRequestAccess: router.requestAccess,
                        onOpenRequest: router.openRequest
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ServerSwitcherMenu()
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: AuthRouter.Route.self) { route in
                switch route {
                case let .newRegistrationRequest(email, comment):
                    RegistrationRequestView(
                        email: email,
                        comment: comment,
                        onSubmitted: router.showSubmittedRequest,
                        onAlreadyApproved: router.register
                    )

                case .registrationRequestStatus:
                    RegistrationStatusView(
                        onDismiss: router.dismiss,
                        onRegister: router.register,
                        onResubmit: router.resubmit(from:)
                    )

                case .register:
                    RegisterView(onRegistered: { email in
                        viewModel?.email = email
                        router.finishRegistration()
                    })
                }
            }
        }
        .task {
            if viewModel == nil {
                viewModel = container.buildLoginViewModel()
            }
        }
    }
}

#Preview {
    let server = Server(.http, "hub.local:8080", remote: false, label: "Home")
    return LoginView()
        .inject(AppContainer.preview().withServers([server]).build())
}
