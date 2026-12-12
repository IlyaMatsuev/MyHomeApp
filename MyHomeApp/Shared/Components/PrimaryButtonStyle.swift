import SwiftUI

/// The accent-filled call to action; dims when the button is disabled. `isLoading` only swaps the label for
/// a spinner, so the caller still disables the button while its work runs.
struct PrimaryButtonStyle: ButtonStyle {
    var isLoading = false

    // SwiftUI's own key, written by `.disabled(_:)`: `ButtonStyle.Configuration` doesn't carry the enabled state.
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .opacity(isLoading ? 0 : 1)
            if isLoading {
                ProgressView()
                    .tint(Color("TextOnAccent"))
            }
        }
        .font(.headline)
        .foregroundStyle(Color("TextOnAccent"))
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(Color("AccentPrimary"), in: .rect(cornerRadius: 12))
        .opacity(isEnabled ? 1 : 0.5)
        .opacity(configuration.isPressed ? 0.7 : 1)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }

    static func primary(isLoading: Bool) -> PrimaryButtonStyle {
        PrimaryButtonStyle(isLoading: isLoading)
    }
}

#Preview {
    VStack(spacing: 12) {
        Button("Enabled") {}
            .buttonStyle(.primary)
        Button("Disabled") {}
            .buttonStyle(.primary)
            .disabled(true)
        Button("Loading") {}
            .buttonStyle(.primary(isLoading: true))
            .disabled(true)
    }
    .padding(24)
    .background(Color("BackgroundPrimary"))
}
