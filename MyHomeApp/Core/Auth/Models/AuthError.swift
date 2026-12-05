enum AuthError: Error, Equatable {
    case invalidLoginCredentials
    case sessionExpired
    case emailAlreadyTaken
    case validation(String)

    // Not AuthError itself: its sessionExpired case would clash with the shared sessionExpired wording.
    private enum AccountError: HubEntityError {
        // A 404 from an auth endpoint is a misrouted request, not a missing account.
        static var notFound: String { generic }
        static let conflict = "An account for this email already exists"
    }

    static func text(for error: any Error) -> String {
        guard let authError = error as? Self else {
            // The auth screens have no session yet, so a 401/403 there can't mean it expired.
            switch error as? HubAPIError {
            case .unauthorized, .forbidden: return AccountError.generic
            default: return AccountError.text(for: error)
            }
        }

        switch authError {
        case .invalidLoginCredentials: return "Invalid email or password"
        case .sessionExpired: return AccountError.sessionExpired
        case .emailAlreadyTaken: return AccountError.conflict
        case .validation(let message): return message
        }
    }
}
