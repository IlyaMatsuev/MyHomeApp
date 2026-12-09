enum ServerConfigError: Error, Equatable {
    case encoding(Error)
    case decoding(Error)
    case emptyList

    private enum ConfigError: HubEntityError {
        // Server configs live on the device, so no hub status can reach them
        static var notFound: String { generic }
        static var conflict: String { generic }
    }

    static func text(for error: any Error) -> String {
        guard let configError = error as? Self else {
            return ConfigError.text(for: error)
        }

        switch configError {
        case .emptyList: return "Cannot save an empty list of servers. You must add at least one."
        case .encoding, .decoding: return ConfigError.generic
        }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.emptyList, .emptyList),
             (.encoding, .encoding),
             (.decoding, .decoding):
            true

        default: false
        }
    }
}
