import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            Color.backgroundPrimary
                .ignoresSafeArea()

            TabView {
                DevicesView()
                    .tabItem {
                        Label("Devices", systemImage: "lightbulb.fill")
                    }
                ScenariosView()
                    .tabItem {
                        Label("Scenarios", systemImage: "wand.and.stars")
                    }
                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
            }
            .tint(.accentPrimary)
        }
    }
}

#Preview {
    ContentView().inject(AppContainer.preview().build())
}
