import SwiftUI

struct SettingsView: View {
    @Environment(SessionStore.self) private var sessionStore

    var body: some View {
        ZStack {
            Color.backgroundPrimary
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
        .buttonStyle(.secondary(tint: .danger))
    }
}

#Preview {
    SettingsView().inject(AppContainer.preview().build())
}
