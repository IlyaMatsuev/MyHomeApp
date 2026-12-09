import Foundation
import Testing
@testable import MyHomeApp

struct ServerConfigErrorTests {
    private struct SampleError: LocalizedError {
        var errorDescription: String? { "Boom" }
    }

    // MARK: - text(for:) — server config cases

    @Test
    func emptyListAsksToAddAtLeastOneServer() {
        let text = ServerConfigError.text(for: ServerConfigError.emptyList)

        #expect(text == "Cannot save an empty list of servers. You must add at least one.")
    }

    @Test(arguments: [ServerConfigError.encoding(SampleError()), .decoding(SampleError())])
    func persistenceFailureShowsTheGenericMessageInsteadOfTheUnderlyingError(error: ServerConfigError) {
        #expect(ServerConfigError.text(for: error) == "Oops... Something went wrong")
    }

    // MARK: - text(for:) — other errors

    @Test
    func keychainFailureShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(ServerConfigError.text(for: KeychainItem.Failure(status: -1)) == "Oops... Something went wrong")
    }

    @Test
    func nonConfigErrorShowsTheGenericMessageInsteadOfItsOwnDescription() {
        #expect(ServerConfigError.text(for: SampleError()) == "Oops... Something went wrong")
    }
}
