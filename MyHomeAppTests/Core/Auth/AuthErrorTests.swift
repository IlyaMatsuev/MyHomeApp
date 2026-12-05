import Foundation
import Testing
@testable import MyHomeApp

struct AuthErrorTests {
    private struct SampleError: LocalizedError {
        var errorDescription: String? { "Boom" }
    }

    // MARK: - text(for:) — auth cases

    @Test
    func invalidLoginCredentialsSaysTheEmailOrPasswordIsWrong() {
        #expect(AuthError.text(for: AuthError.invalidLoginCredentials) == "Invalid email or password")
    }

    @Test
    func emailAlreadyTakenSaysTheAccountExists() {
        #expect(AuthError.text(for: AuthError.emailAlreadyTaken) == "An account for this email already exists")
    }

    @Test
    func sessionExpiredAsksToLogInAgain() {
        #expect(AuthError.text(for: AuthError.sessionExpired) == "Your session has expired, please log in again")
    }

    @Test
    func validationShowsTheHubsOwnMessage() {
        let message = "Your registration request has been cancelled. Please submit a new registration request."

        #expect(AuthError.text(for: AuthError.validation(message)) == message)
    }

    // MARK: - text(for:) — hub errors

    @Test(arguments: [HubAPIError.transport, .noServerSelected])
    func unreachableHubReportsNoInternetConnection(error: HubAPIError) {
        #expect(AuthError.text(for: error) == "No Internet connection")
    }

    @Test
    func rateLimitedRequestAsksToTryAgainLater() {
        #expect(AuthError.text(for: HubAPIError.tooManyRequests) == "Too many requests. Try again in a moment")
    }

    @Test(arguments: [HubAPIError.unauthorized, .forbidden])
    func rejectedRequestShowsTheGenericMessageRatherThanAnExpiredSession(error: HubAPIError) {
        #expect(AuthError.text(for: error) == "Oops... Something went wrong")
    }

    @Test
    func notFoundShowsTheGenericMessageRatherThanAMissingAccount() {
        #expect(AuthError.text(for: HubAPIError.notFound) == "Oops... Something went wrong")
    }

    @Test
    func conflictSaysTheAccountExists() {
        #expect(AuthError.text(for: HubAPIError.conflict) == "An account for this email already exists")
    }

    // MARK: - text(for:) — other errors

    @Test
    func nonHubErrorShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(AuthError.text(for: SampleError()) == "Oops... Something went wrong")
    }
}
