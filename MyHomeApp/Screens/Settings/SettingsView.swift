import SwiftUI

struct SettingsView: View {
    @Environment(SessionStore.self) private var sessionStore

    var body: some View {
        ZStack {
            Color("BackgroundPrimary")
                .ignoresSafeArea()

            VStack {
                Spacer()
                logoutButton
            }
            .padding(24)
        }
    }

    private var logoutButton: some View {
        Button("Log out", role: .destructive) {
            sessionStore.logout()
        }
        .buttonStyle(.secondary(tint: Color("Danger")))
    }
}

#Preview {
    SettingsView().inject(AppContainer.preview().build())
}
