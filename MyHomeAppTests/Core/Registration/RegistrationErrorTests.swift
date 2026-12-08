import Foundation
import Testing
@testable import MyHomeApp

struct RegistrationErrorTests {
    private struct SampleError: LocalizedError {
        var errorDescription: String? { "Boom" }
    }

    // MARK: - text(for:) — registration cases

    @Test
    func alreadyRequestedSaysARequestForTheEmailExists() {
        #expect(RegistrationError.text(for: RegistrationError.alreadyRequested) == "An access request for this email already exists")
    }

    @Test
    func requestNotFoundSaysTheRequestNoLongerExists() {
        #expect(RegistrationError.text(for: RegistrationError.requestNotFound) == "This access request no longer exists")
    }

    @Test
    func blockedSaysTheEmailIsBlocked() {
        #expect(RegistrationError.text(for: RegistrationError.blocked) == "This email has been blocked from making requests")
    }

    @Test(arguments: [RegistrationError.encoding(SampleError()), .decoding(SampleError())])
    func persistenceFailureShowsTheGenericMessageInsteadOfTheUnderlyingError(error: RegistrationError) {
        #expect(RegistrationError.text(for: error) == "Oops... Something went wrong")
    }

    @Test
    func unexpectedShowsTheGenericMessage() {
        #expect(RegistrationError.text(for: RegistrationError.unexpected) == "Oops... Something went wrong")
    }

    // MARK: - text(for:) — hub errors

    @Test(arguments: [HubAPIError.transport, .noServerSelected])
    func unreachableHubReportsNoInternetConnection(error: HubAPIError) {
        #expect(RegistrationError.text(for: error) == "No Internet connection")
    }

    @Test
    func rateLimitedRequestAsksToTryAgainLater() {
        #expect(RegistrationError.text(for: HubAPIError.tooManyRequests) == "Too many requests. Try again in a moment")
    }

    @Test
    func validationShowsTheHubsOwnMessage() {
        #expect(RegistrationError.text(for: HubAPIError.validation("email", "Email is invalid")) == "Email is invalid")
    }

    @Test(arguments: [HubAPIError.unauthorized, .forbidden])
    func rejectedRequestShowsTheGenericMessageRatherThanAnExpiredSession(error: HubAPIError) {
        #expect(RegistrationError.text(for: error) == "Oops... Something went wrong")
    }

    @Test
    func notFoundSaysTheRequestNoLongerExists() {
        #expect(RegistrationError.text(for: HubAPIError.notFound) == "This access request no longer exists")
    }

    @Test
    func conflictSaysARequestForTheEmailExists() {
        #expect(RegistrationError.text(for: HubAPIError.conflict) == "An access request for this email already exists")
    }

    // MARK: - text(for:) — other errors

    @Test
    func nonHubErrorShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(RegistrationError.text(for: SampleError()) == "Oops... Something went wrong")
    }
}
