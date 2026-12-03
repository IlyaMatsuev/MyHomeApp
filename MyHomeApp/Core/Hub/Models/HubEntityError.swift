/// User-facing copy for a failed hub call about one kind of entity. A domain's `FooError` conforms and supplies
/// only the wording that depends on the entity; `text(for:)` and the shared wording come from the extension.
protocol HubEntityError {
    static var notFound: String { get }
    static var conflict: String { get }
}

extension HubEntityError {
    // Protocol extensions can't hold stored properties, so this read-only computed property is the constant.
    static var generic: String { "Oops... Something went wrong" }

    static func text(for error: any Error) -> String {
        // Services throw untyped errors, but HubAPIClient wraps every network and hub failure, so anything else is
        // a client bug or a preview mock whose description was never written for users.
        text(for: (error as? HubAPIError) ?? .unexpected)
    }

    static func text(for error: HubAPIError) -> String {
        switch error {
        case .transport, .noServerSelected:
            return "No Internet connection"

        case .unauthorized, .forbidden:
            return "Your session has expired, please log in again"

        case .notFound:
            return notFound

        case .validation(_, let message):
            return message

        case .conflict:
            return conflict

        case .tooManyRequests:
            return "Too many requests. Try again in a moment"

        case .decoding, .unexpected:
            return generic
        }
    }
}
