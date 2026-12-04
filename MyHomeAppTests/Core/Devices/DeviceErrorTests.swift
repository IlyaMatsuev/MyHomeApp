import Testing
@testable import MyHomeApp

struct DeviceErrorTests {
    @Test
    func notFoundSaysTheDeviceIsGone() {
        #expect(DeviceError.text(for: HubAPIError.notFound) == "This device does not exist anymore. Try refreshing the page")
    }

    @Test
    func conflictSaysTheDeviceAlreadyExists() {
        #expect(DeviceError.text(for: HubAPIError.conflict) == "A device with these details already exists")
    }
}
