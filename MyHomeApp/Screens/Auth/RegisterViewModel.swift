import Foundation
import Observation

@Observable
@MainActor
final class RegisterViewModel {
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
    var confirmPassword: String = "" {
        didSet { errorMessage = nil }
    }

    var isEmailValid: Bool {
        email.isValidEmail
    }

    var showEmailError: Bool {
        !email.isEmpty && !isEmailValid
    }

    var passwordsMatch: Bool {
        password == confirmPassword
    }

    var showPasswordMismatch: Bool {
        !confirmPassword.isEmpty && !passwordsMatch
    }

    var canSubmit: Bool {
        !loading && isEmailValid && !password.isEmpty && passwordsMatch
    }

    init(sessionStore: SessionStore, registrationStore: RegistrationStore) {
        self.sessionStore = sessionStore
        self.registrationStore = registrationStore
        self.email = registrationStore.pendingRequest?.email ?? ""
    }

    @discardableResult
    func register() async -> Bool {
        guard canSubmit else { return false }

        loading = true
        errorMessage = nil
        defer { loading = false }
        do {
            try await sessionStore.register(email: email, password: password)
            // The approved request is used up once its account exists.
            registrationStore.clear()
            return true
        } catch {
            errorMessage = AuthError.text(for: error)
            return false
        }
    }
}
