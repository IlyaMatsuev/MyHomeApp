/// User-facing copy for a failed hub call. Domains wrap it in their own `FooError.text(for:)` and supply
/// only the wording that depends on what was being acted on.
enum HubError {
    static let generic = "Oops... Something went wrong"

    static func text(for error: Error, notFound: String, conflict: String) -> String {
        // HubAPIClient wraps every network and hub failure, so anything else is a client bug or a preview mock
        // whose description was never written for users.
        guard let apiError = error as? HubAPIError else { return generic }

        switch apiError {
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
