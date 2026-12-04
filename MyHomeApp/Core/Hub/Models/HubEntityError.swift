/// User-facing copy for a failed hub call about one kind of entity. A domain's `FooError` conforms and supplies
/// only the wording that depends on the entity; `text(for:)` and the shared wording come from the extension.
protocol HubEntityError {
    static var notFound: String { get }
    static var conflict: String { get }
}

extension HubEntityError {
    // Protocol extensions can't hold constant
    static var generic: String { "Oops... Something went wrong" }
    static var noInternetConnection: String { "No Internet connection" }
    static var sessionExpired: String { "Your session has expired, please log in again" }
    static var tooManyRequests: String { "Too many requests. Try again in a moment" }

    static func text(for error: any Error) -> String {
        text(for: (error as? HubAPIError) ?? .unexpected)
    }

    static func text(for error: HubAPIError) -> String {
        switch error {
        case .transport, .noServerSelected:
            return noInternetConnection

        case .unauthorized, .forbidden:
            return sessionExpired

        case .notFound:
            return notFound

        case .validation(_, let message):
            return message

        case .conflict:
            return conflict

        case .tooManyRequests:
            return tooManyRequests

        case .decoding, .unexpected:
            return generic
        }
    }
}
