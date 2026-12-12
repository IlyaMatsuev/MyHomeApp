import Observation

@Observable
@MainActor
final class LoginRouter {
    enum Route: Hashable {
        case newRegistrationRequest(email: String, comment: String)
        case registrationRequestStatus
        case register
    }

    var path: [Route] = []

    func requestAccess() {
        path.append(.newRegistrationRequest(email: "", comment: ""))
    }

    func openRequest() {
        path.append(.registrationRequestStatus)
    }

    // Replaces the form so going back from the status lands on login, not on the submitted form.
    func showSubmittedRequest() {
        path = [.registrationRequestStatus]
    }

    func resubmit(from request: RegistrationRequest) {
        path.append(.newRegistrationRequest(email: request.email, comment: request.requesterComment ?? ""))
    }

    func register() {
        path.append(.register)
    }

    func finishRegistration() {
        path.removeAll()
    }

    func dismiss() {
        path.removeAll()
    }
}
