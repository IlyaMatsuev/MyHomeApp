import SwiftUI

struct LoginView: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: LoginViewModel?
    @State private var router = LoginRouter()

    var body: some View {
        NavigationStack(path: $router.path) {
            ZStack {
                Color("BackgroundPrimary").ignoresSafeArea()

                if let viewModel {
                    LoginScreen(
                        viewModel: viewModel,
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
            .navigationDestination(for: LoginRouter.Route.self) { route in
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
                    RegisterView(onRegistered: {
                        viewModel?.finishRegistration()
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
