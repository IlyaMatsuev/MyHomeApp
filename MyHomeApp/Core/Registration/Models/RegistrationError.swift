enum RegistrationError: Error, Equatable {
    case alreadyRequested
    case requestNotFound
    case blocked
    case encoding(Error)
    case decoding(Error)
    case unexpected

    private enum RequestError: HubEntityError {
        static let notFound = "This access request no longer exists"
        static let conflict = "An access request for this email already exists"
    }

    static func text(for error: any Error) -> String {
        guard let registrationError = error as? Self else {
            // Registration happens before login, so a 401/403 there can't mean the session expired.
            switch error as? HubAPIError {
            case .unauthorized, .forbidden: return RequestError.generic
            default: return RequestError.text(for: error)
            }
        }

        switch registrationError {
        case .alreadyRequested: return RequestError.conflict
        case .requestNotFound: return RequestError.notFound
        case .blocked: return "This email has been blocked from making requests"
        case .encoding, .decoding, .unexpected: return RequestError.generic
        }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.alreadyRequested, .alreadyRequested),
             (.requestNotFound, .requestNotFound),
             (.blocked, .blocked),
             (.encoding, .encoding),
             (.decoding, .decoding),
             (.unexpected, .unexpected):
            true

        default: false
        }
    }
}
