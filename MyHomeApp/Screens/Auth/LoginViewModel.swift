import Foundation
import Observation

@Observable
@MainActor
final class LoginViewModel {
    private let sessionStore: SessionStore
    private let registrationStore: RegistrationStore

    private(set) var loading = false
    private(set) var errorMessage: String?

    var email: String = "" {
        didSet { errorMessage = nil }
    }
    var password: String = "" {
        didSet { errorMessage = nil }
    }

    var isEmailValid: Bool {
        email.isValidEmail
    }

    var isPasswordValid: Bool {
        !password.isEmpty
    }

    var showEmailError: Bool {
        !email.isEmpty && !isEmailValid
    }

    var canSubmit: Bool {
        !loading && isEmailValid && isPasswordValid
    }

    var hasPendingRequest: Bool {
        registrationStore.hasPendingRequest
    }

    init(sessionStore: SessionStore, registrationStore: RegistrationStore) {
        self.sessionStore = sessionStore
        self.registrationStore = registrationStore
    }

    func submit() async {
        guard canSubmit else { return }

        loading = true
        errorMessage = nil
        do {
            try await sessionStore.login(email: email, password: password)
        } catch {
            errorMessage = AuthError.text(for: error)
        }
        loading = false
    }

    /// Prefills the form with the email of the access request the new account came from (blank without one),
    /// then drops that request.
    func finishRegistration() {
        email = registrationStore.pendingRequest?.email ?? ""
        registrationStore.clear()
    }
}
