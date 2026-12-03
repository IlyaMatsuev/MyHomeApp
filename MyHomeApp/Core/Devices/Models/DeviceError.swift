enum DeviceError: HubEntityError {
    static let notFound = "This device does not exist anymore. Try refreshing the page"
    static let conflict = "A device with these details already exists"
}
