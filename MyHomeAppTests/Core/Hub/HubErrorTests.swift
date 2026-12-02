import Foundation
import Testing
@testable import MyHomeApp

struct HubErrorTests {
    private struct SampleError: LocalizedError {
        var errorDescription: String? { "Boom" }
    }

    private func text(for error: Error) -> String {
        HubError.text(for: error, notFound: "Gone", conflict: "Clash")
    }

    // MARK: - text(for:notFound:conflict:) — shared wording

    @Test(arguments: [HubAPIError.transport, .noServerSelected])
    func unreachableHubReportsNoInternetConnection(error: HubAPIError) {
        #expect(text(for: error) == "No Internet connection")
    }

    @Test(arguments: [HubAPIError.unauthorized, .forbidden])
    func rejectedTokenReportsAnExpiredSession(error: HubAPIError) {
        #expect(text(for: error) == "Your session has expired, please log in again")
    }

    @Test
    func tooManyRequestsAsksToTryAgainLater() {
        #expect(text(for: HubAPIError.tooManyRequests) == "Too many requests. Try again in a moment")
    }

    @Test
    func validationShowsTheHubsOwnMessage() {
        #expect(text(for: HubAPIError.validation("name", "Name is taken")) == "Name is taken")
    }

    @Test(arguments: [HubAPIError.decoding("missing key"), .unexpected])
    func unreadableOrUnexpectedResponseShowsTheGenericMessage(error: HubAPIError) {
        #expect(text(for: error) == HubError.generic)
    }

    // MARK: - text(for:notFound:conflict:) — domain wording

    @Test
    func notFoundShowsTheDomainsWording() {
        #expect(text(for: HubAPIError.notFound) == "Gone")
    }

    @Test
    func conflictShowsTheDomainsWording() {
        #expect(text(for: HubAPIError.conflict) == "Clash")
    }

    // MARK: - text(for:notFound:conflict:) — errors that aren't HubAPIError

    @Test
    func nonHubErrorShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(text(for: SampleError()) == HubError.generic)
    }
}
