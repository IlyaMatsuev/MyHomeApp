import Foundation
import AnyCodable
import Testing
@testable import MyHomeApp

struct DeviceRowLayoutTests {
    // MARK: - Boolean controls

    @Test
    func putsThePrimaryBooleanControlInTheHeader() throws {
        let device = Device.fixture(name: "LED", brand: .shelly)
            .withConfig(MockDeviceConfigs.shellyLED)
            .withControls(["on": true, "brightness": 60])
            .build()

        let toggleItem = try #require(DeviceRowLayout.toggleItem(of: device))
        #expect(toggleItem.name == "on")
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    @Test
    func putsOnlyTheFirstPrimaryBooleanControlInTheHeader() throws {
        let device = makeDevice(controls: [primary("on", .boolean), primary("nightMode", .boolean)])

        let toggleItem = try #require(DeviceRowLayout.toggleItem(of: device))
        #expect(toggleItem.name == "on")
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    // MARK: - Number controls

    @Test
    func showsEveryPrimaryNumberControlAsASlider() {
        let brightness = primary("brightness", .number)
        let temperature = DeviceConfigItem(label: "Temperature", name: "temperature", type: .number)
        let transition = primary("transition", .number)
        let device = makeDevice(controls: [brightness, temperature, transition])

        #expect(DeviceRowLayout.widgets(of: device) == [.slider(brightness), .slider(transition)])
    }

    // MARK: - String commands

    @Test
    func showsThePrimaryStringCommandAsATextField() throws {
        let device = Device.fixture(name: "Nest", type: .speaker, brand: .google)
            .withConfig(MockDeviceConfigs.googleSpeaker)
            .build()
        let text = try #require(MockDeviceConfigs.googleSpeaker.commandItems.first)

        #expect(DeviceRowLayout.widgets(of: device) == [.commandField(text)])
    }

    @Test
    func showsOnlyTheFirstPrimaryStringCommandAsATextField() {
        let text = primary("text", .string)
        let device = makeDevice(commands: [text, primary("announcement", .string)])

        #expect(DeviceRowLayout.widgets(of: device) == [.commandField(text)])
    }

    // MARK: - Boolean commands

    @Test
    func showsTheUnlockCommandOfALockAsItsOnlyButton() throws {
        let device = Device.fixture(name: "Door", type: .lock, brand: .esp32)
            .withConfig(MockDeviceConfigs.esp32Lock)
            .withControls(["on": true, "unlockTimeout": 5000])
            .build()
        let unlock = try #require(MockDeviceConfigs.esp32Lock.commandItems.first)

        #expect(DeviceRowLayout.toggleItem(of: device) == nil)
        #expect(DeviceRowLayout.widgets(of: device) == [
            .commandButtons(unlock, [DeviceRowLayout.CommandButton(title: "Unlock", value: true)])
        ])
    }

    @Test
    func showsOneButtonPerOptionOfAPrimaryBooleanCommand() {
        let power = primary("power", .boolean, values: [
            DeviceConfigItemOption(label: "On", name: "true", path: "on_press"),
            DeviceConfigItemOption(label: "Off", name: "false", path: "off_press")
        ])
        let device = makeDevice(commands: [power])

        #expect(DeviceRowLayout.widgets(of: device) == [
            .commandButtons(power, [
                DeviceRowLayout.CommandButton(title: "On", value: true),
                DeviceRowLayout.CommandButton(title: "Off", value: false)
            ])
        ])
    }

    @Test
    func skipsAnOptionWhoseNameIsNotABoolean() {
        let dimmer = primary("dimmer", .boolean, values: [
            DeviceConfigItemOption(label: "Up", name: "true", path: nil),
            DeviceConfigItemOption(label: "Hold", name: "hold", path: nil)
        ])
        let device = makeDevice(commands: [dimmer])

        #expect(DeviceRowLayout.widgets(of: device) == [
            .commandButtons(dimmer, [DeviceRowLayout.CommandButton(title: "Up", value: true)])
        ])
    }

    @Test
    func leavesABooleanCommandWithoutABooleanOptionOffTheRow() {
        let scene = primary("scene", .boolean, values: [DeviceConfigItemOption(label: "Hold", name: "hold", path: nil)])
        let device = makeDevice(commands: [scene])

        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    // MARK: - Items the row has no widget for

    @Test(arguments: [DeviceConfigItemType.string, .enumeration, .object, .unsupported("matrix")])
    func leavesAPrimaryControlOfAnotherTypeInTheSheet(type: DeviceConfigItemType) {
        let device = makeDevice(controls: [primary("setting", type)])

        #expect(DeviceRowLayout.toggleItem(of: device) == nil)
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    @Test(arguments: [DeviceConfigItemType.number, .enumeration, .object, .unsupported("matrix")])
    func leavesAPrimaryCommandOfAnotherTypeInTheSheet(type: DeviceConfigItemType) {
        let device = makeDevice(commands: [primary("action", type)])

        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    @Test
    func showsNoWidgetForAPrimaryMeasurement() {
        let device = Device.fixture(name: "Remote", type: .remote, brand: .philips)
            .withConfig(MockDeviceConfigs.philipsRemote)
            .withMeasurements(["battery": 100, "linkquality": 204])
            .build()

        #expect(DeviceRowLayout.toggleItem(of: device) == nil)
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    // MARK: - Items that are not primary

    @Test
    func leavesItemsWithoutThePrimaryFlagOffTheRow() {
        let config = DeviceConfig(
            commands: [
                DeviceConfigItem(label: "Text", name: "text", type: .string),
                DeviceConfigItem(label: "Unlock", name: "unlock", type: .boolean)
            ],
            controls: [
                DeviceConfigItem(label: "On", name: "on", type: .boolean),
                DeviceConfigItem(label: "Brightness", name: "brightness", type: .number)
            ],
            measurements: nil
        )
        let device = Device.fixture(name: "Legacy").withConfig(config).build()

        #expect(DeviceRowLayout.toggleItem(of: device) == nil)
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    @Test
    func leavesTheControlsOfADeviceWithoutAConfigOffTheRow() {
        let device = Device.fixture(name: "Unknown")
            .withControls(["on": true, "brightness": 60])
            .build()

        #expect(DeviceRowLayout.toggleItem(of: device) == nil)
        #expect(DeviceRowLayout.widgets(of: device).isEmpty)
    }

    // MARK: - Order

    @Test
    func ordersTheControlsBeforeTheCommandsEachInConfigOrder() {
        let device = makeDevice(
            controls: [primary("warmth", .number), primary("brightness", .number)],
            commands: [primary("pulse", .boolean), primary("text", .string), primary("ring", .boolean)]
        )

        let ids = DeviceRowLayout.widgets(of: device).map(\.id)
        #expect(ids == ["slider-warmth", "slider-brightness", "buttons-pulse", "field-text", "buttons-ring"])
    }

    // MARK: - Measurements summary

    @Test
    func summarisesEveryMeasurementWithItsLabel() {
        let device = Device.fixture(name: "Remote", type: .remote, brand: .philips)
            .withConfig(MockDeviceConfigs.philipsRemote)
            .withMeasurements(["battery": 100, "linkquality": 204])
            .build()

        #expect(DeviceRowLayout.measurementsSummary(of: device) == "Battery level 100 · Connection quality 204")
    }

    @Test
    func skipsMeasurementsTheDeviceHasNotReportedYet() {
        let device = Device.fixture(name: "Plug", type: .plug, brand: .shelly)
            .withConfig(MockDeviceConfigs.shellyPlug)
            .withMeasurements(["power": 27.5])
            .build()

        #expect(DeviceRowLayout.measurementsSummary(of: device) == "Power 27.5")
    }

    @Test
    func summarisesNothingWhenThereAreNoMeasurements() {
        let device = Device.fixture(name: "LED", brand: .tuya)
            .withConfig(MockDeviceConfigs.tuyaLED)
            .withControls(["on": true])
            .build()

        #expect(DeviceRowLayout.measurementsSummary(of: device) == nil)
    }

    // MARK: - Helpers

    private func primary(
        _ name: String,
        _ type: DeviceConfigItemType,
        values: [DeviceConfigItemOption]? = nil
    ) -> DeviceConfigItem {
        DeviceConfigItem(label: name.capitalized, name: name, type: type, primary: true, values: values)
    }

    private func makeDevice(controls: [DeviceConfigItem]? = nil, commands: [DeviceConfigItem]? = nil) -> Device {
        Device.fixture(name: "Device")
            .withConfig(DeviceConfig(commands: commands, controls: controls, measurements: nil))
            .build()
    }
}
