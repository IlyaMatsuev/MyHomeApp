import Foundation
import AnyCodable

/// Decides which of a device's config items go on its list row, and as which widget.
///
/// The hub marks the items that belong on a device's preview as `primary`; the widget follows from the
/// item's section and type alone. Every other item, and any primary one the row has no widget for, stays
/// in the device sheet.
enum DeviceRowLayout {
    enum Widget: Identifiable, Hashable {
        case slider(DeviceConfigItem)
        case commandField(DeviceConfigItem)
        case commandButtons(DeviceConfigItem, [CommandButton])

        var id: String {
            switch self {
            case .slider(let item): "slider-\(item.name)"
            case .commandField(let item): "field-\(item.name)"
            case .commandButtons(let item, _): "buttons-\(item.name)"
            }
        }
    }

    struct CommandButton: Identifiable, Hashable {
        let title: String
        let value: Bool

        var id: Bool { value }
    }

    /// The header's toggle: the first primary boolean control. Any others stay in the sheet.
    static func toggleItem(of device: Device) -> DeviceConfigItem? {
        device.controlItems.first { $0.isPrimary && $0.type == .boolean }
    }

    /// The widgets below the header: primary controls, then primary commands, each in config order.
    /// Only the first primary string command gets a field.
    static func widgets(of device: Device) -> [Widget] {
        let sliders = device.controlItems
            .filter { $0.isPrimary && $0.type == .number }
            .map(Widget.slider)

        let commands = device.commandItems.filter(\.isPrimary)
        let fieldItem = commands.first { $0.type == .string }
        let commandWidgets = commands.compactMap { item -> Widget? in
            switch item.type {
            case .string:
                return item.id == fieldItem?.id ? .commandField(item) : nil

            case .boolean:
                let buttons = commandButtons(of: item)
                return buttons.isEmpty ? nil : .commandButtons(item, buttons)

            case .number, .enumeration, .object, .unsupported:
                return nil
            }
        }

        return sliders + commandWidgets
    }

    /// A single read-only line summarising every measurement the device reports.
    static func measurementsSummary(of device: Device) -> String? {
        let parts = device.measurementItems.compactMap { item -> String? in
            guard let value = device.measurementValue(of: item), !(value.value is NSNull) else { return nil }
            return "\(item.label) \(DeviceConfigValue.text(of: value, for: item))"
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func commandButtons(of item: DeviceConfigItem) -> [CommandButton] {
        guard !item.options.isEmpty else {
            return [CommandButton(title: item.label, value: true)]
        }

        // A boolean's options are named "true" / "false"; any other name has no boolean to send.
        return item.options.compactMap { option in
            Bool(option.name).map { CommandButton(title: option.label, value: $0) }
        }
    }
}
