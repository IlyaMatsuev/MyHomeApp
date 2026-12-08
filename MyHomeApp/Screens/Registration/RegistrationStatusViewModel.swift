import Foundation
import Observation
import os

@Observable
@MainActor
final class RegistrationStatusViewModel {
    private static let logger = Logger(subsystem: "MyHomeApp", category: "RegistrationStatusViewModel")

    private let registrationStore: RegistrationStore

    private(set) var refreshing = false
    private(set) var cancelling = false
    private(set) var errorMessage: String?

    var request: RegistrationRequest? {
        registrationStore.pendingRequest
    }

    init(registrationStore: RegistrationStore) {
        self.registrationStore = registrationStore
    }

    func refresh() async {
        guard !refreshing else { return }

        refreshing = true
        errorMessage = nil
        do {
            try await registrationStore.refreshStatus()
        } catch {
            errorMessage = RegistrationError.text(for: error)
            Self.logger.error("Failed to refresh the access request: \(String(describing: error))")
        }
        refreshing = false
    }

    func cancel() async {
        guard !cancelling else { return }

        cancelling = true
        await registrationStore.cancelAndClear()
        cancelling = false
    }
}
