import SwiftUI

struct RegisterView: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: RegisterViewModel?

    var onRegistered: (String) -> Void = { _ in }

    var body: some View {
        ZStack {
            Color("BackgroundPrimary").ignoresSafeArea()

            if let viewModel {
                RegisterScreen(viewModel: viewModel, onRegistered: onRegistered)
            }
        }
        .navigationTitle("Create Account")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if viewModel == nil {
                viewModel = container.buildRegisterViewModel()
            }
        }
    }
}

#Preview {
    let request = RegistrationRequest(
        externalId: "abc",
        email: "new@home.dev",
        requesterComment: nil,
        status: .approved,
        role: .resident,
        blocked: false
    )
    return NavigationStack {
        RegisterView(onRegistered: { _ in })
            .inject(AppContainer.preview().withRegistrationRequest(request).build())
    }
}
