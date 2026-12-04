import Foundation
import Testing
@testable import MyHomeApp

struct HubEntityErrorTests {
    private enum SampleEntityError: HubEntityError {
        static let notFound = "Gone"
        static let conflict = "Clash"
    }

    private struct SampleError: LocalizedError {
        var errorDescription: String? { "Boom" }
    }

    // MARK: - text(for:) — shared wording

    @Test(arguments: [HubAPIError.transport, .noServerSelected])
    func unreachableHubReportsNoInternetConnection(error: HubAPIError) {
        #expect(SampleEntityError.text(for: error) == "No Internet connection")
    }

    @Test(arguments: [HubAPIError.unauthorized, .forbidden])
    func rejectedTokenReportsAnExpiredSession(error: HubAPIError) {
        #expect(SampleEntityError.text(for: error) == "Your session has expired, please log in again")
    }

    @Test
    func tooManyRequestsAsksToTryAgainLater() {
        #expect(SampleEntityError.text(for: HubAPIError.tooManyRequests) == "Too many requests. Try again in a moment")
    }

    @Test
    func validationShowsTheHubsOwnMessage() {
        #expect(SampleEntityError.text(for: HubAPIError.validation("name", "Name is taken")) == "Name is taken")
    }

    @Test(arguments: [HubAPIError.decoding("missing key"), .unexpected])
    func unreadableOrUnexpectedResponseShowsTheGenericMessage(error: HubAPIError) {
        #expect(SampleEntityError.text(for: error) == "Oops... Something went wrong")
    }

    // MARK: - text(for:) — entity wording

    @Test
    func notFoundShowsTheEntitysWording() {
        #expect(SampleEntityError.text(for: HubAPIError.notFound) == "Gone")
    }

    @Test
    func conflictShowsTheEntitysWording() {
        #expect(SampleEntityError.text(for: HubAPIError.conflict) == "Clash")
    }

    // MARK: - text(for:) — untyped errors

    @Test
    func hubErrorThrownUntypedKeepsItsMessage() {
        let error: any Error = HubAPIError.notFound

        #expect(SampleEntityError.text(for: error) == "Gone")
    }

    @Test
    func nonHubErrorShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(SampleEntityError.text(for: SampleError()) == SampleEntityError.generic)
    }
}
