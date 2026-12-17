import SwiftUI
import AnyCodable

struct DeviceListRow: View {
    let device: Device
    let viewModel: DevicesViewModel
    let onEditDevice: (Device) -> Void

    @State private var commandText = ""

    private var loading: Bool { viewModel.isLoading(device) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            ForEach(DeviceRowLayout.widgets(of: device)) { widget in
                switch widget {
                case .slider(let item):
                    slider(for: item)

                case .commandField(let item):
                    commandField(for: item)

                case let .commandButtons(item, buttons):
                    commandButtons(buttons, of: item)
                }
            }

            if let summary = DeviceRowLayout.measurementsSummary(of: device) {
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
                    .lineLimit(2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onEditDevice(device) }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Text(device.type.emoji)
                .font(.title3)
                .foregroundStyle(.accentPrimary)
                .frame(width: 36, height: 36)
                .background(.backgroundTertiary)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .font(.body)
                    .foregroundStyle(.textPrimary)

                Text("\(device.type.label) · \(device.brand.label)")
                    .font(.subheadline)
                    .foregroundStyle(.textSecondary)
            }

            Spacer(minLength: 12)

            if loading {
                ProgressView().controlSize(.small)
            }

            if let toggleItem = DeviceRowLayout.toggleItem(of: device) {
                toggle(for: toggleItem)
            }
        }
    }

    // MARK: - Main controls

    private func toggle(for item: DeviceConfigItem) -> some View {
        Toggle("", isOn: Binding(
            get: { DeviceConfigValue.bool(device.controlValue(of: item)) ?? false },
            set: { viewModel.setControl(device.id, name: item.name, to: AnyCodable($0)) }
        ))
        .labelsHidden()
        .tint(.accentPrimary)
        .disabled(loading)
        .accessibilityLabel(item.label)
    }

    @ViewBuilder
    private func slider(for item: DeviceConfigItem) -> some View {
        let range = item.constraints?.numericRange ?? 0...100

        HStack(spacing: 12) {
            Slider(
                value: Binding(
                    get: { clamped(device.controlValue(of: item), to: range) },
                    set: { viewModel.stageControl(device.id, name: item.name, value: AnyCodable($0)) }
                ),
                in: range,
                step: item.constraints?.numericStep ?? 1
            ) { editing in
                if !editing {
                    Task { await viewModel.commitControl(device.id, name: item.name) }
                }
            }
            .tint(.accentPrimary)
            .disabled(loading)
            .accessibilityLabel(item.label)

            Text(DeviceConfigValue.text(of: device.controlValue(of: item), for: item))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.textSecondary)
                .frame(minWidth: 32, alignment: .trailing)
        }
    }

    private func commandField(for item: DeviceConfigItem) -> some View {
        HStack(spacing: 8) {
            TextField(item.label, text: $commandText)
                .font(.subheadline)
                .textInputAutocapitalization(.sentences)
                .foregroundStyle(.textPrimary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(.backgroundTertiary)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .onSubmit { send(item) }

            Button { send(item) } label: {
                Image(systemName: "paperplane.fill")
                    .font(.subheadline)
                    .foregroundStyle(.accentPrimary)
            }
            .buttonStyle(.plain)
            .disabled(commandText.isBlank || loading)
            .opacity(commandText.isBlank || loading ? 0.4 : 1)
            .accessibilityLabel("Send \(item.label)")
        }
    }

    private func commandButtons(_ buttons: [DeviceRowLayout.CommandButton], of item: DeviceConfigItem) -> some View {
        HStack(spacing: 8) {
            ForEach(buttons) { button in
                Button(button.title) { send(button, of: item) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(.accentPrimary)
                    .disabled(loading)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(item.label)
    }

    private func send(_ button: DeviceRowLayout.CommandButton, of item: DeviceConfigItem) {
        Task {
            await viewModel.sendCommand(device.id, name: item.name, value: AnyCodable(button.value), label: button.title)
        }
    }

    private func send(_ item: DeviceConfigItem) {
        let text = commandText.trimmed
        guard !text.isEmpty else { return }
        commandText = ""

        Task {
            await viewModel.sendCommand(device.id, name: item.name, value: AnyCodable(text), label: item.label)
        }
    }

    private func clamped(_ value: AnyCodable?, to range: ClosedRange<Double>) -> Double {
        let number = DeviceConfigValue.number(value) ?? range.lowerBound
        return min(max(number, range.lowerBound), range.upperBound)
    }
}
