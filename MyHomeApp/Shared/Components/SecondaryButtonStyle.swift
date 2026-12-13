import SwiftUI

/// The card-coloured action whose label and spinner take `tint`; dims when the button is disabled. `isLoading`
/// only swaps the label for a spinner, so the caller still disables the button while its work runs.
struct SecondaryButtonStyle: ButtonStyle {
    let tint: Color
    var isLoading = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .opacity(isLoading ? 0 : 1)
            if isLoading {
                ProgressView()
                    .tint(tint)
            }
        }
        .font(.headline)
        .foregroundStyle(tint)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(Color("BackgroundSecondary"), in: .rect(cornerRadius: 12))
        .opacity(isEnabled ? 1 : 0.5)
        .opacity(configuration.isPressed ? 0.7 : 1)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static func secondary(tint: Color, isLoading: Bool = false) -> SecondaryButtonStyle {
        SecondaryButtonStyle(tint: tint, isLoading: isLoading)
    }
}

#Preview {
    VStack(spacing: 12) {
        Button("Enabled") {}
            .buttonStyle(.secondary(tint: Color("AccentPrimary")))
        Button("Destructive", role: .destructive) {}
            .buttonStyle(.secondary(tint: Color("Danger")))
        Button("Disabled") {}
            .buttonStyle(.secondary(tint: Color("Danger")))
            .disabled(true)
        Button("Loading") {}
            .buttonStyle(.secondary(tint: Color("Danger"), isLoading: true))
            .disabled(true)
    }
    .padding(24)
    .background(Color("BackgroundPrimary"))
}
