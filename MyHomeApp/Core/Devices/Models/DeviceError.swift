enum DeviceError {
    static func text(for error: Error) -> String {
        HubError.text(
            for: error,
            notFound: "This device does not exist anymore. Try refreshing the page",
            conflict: "A device with these details already exists"
        )
    }
}
