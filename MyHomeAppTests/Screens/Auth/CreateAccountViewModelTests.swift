import Foundation
import Testing
@testable import MyHomeApp

@MainActor
struct CreateAccountViewModelTests {
    private let service: StubAuthService
    private let store: SessionStore
    private let registrationPersistence: InMemoryRegistrationPersistence
    private let registrationStore: RegistrationStore
    private let viewModel: RegisterViewModel

    init() async {
        service = StubAuthService()
        store = SessionStore(service: service, tokenPersistence: InMemoryAuthTokenPersistence())
        registrationPersistence = InMemoryRegistrationPersistence(
            initial: .fixture(email: "new@home.dev", status: .approved)
        )
        registrationStore = RegistrationStore(service: StubRegistrationService(), persistence: registrationPersistence)
        await registrationStore.load()
        viewModel = RegisterViewModel(sessionStore: store, registrationStore: registrationStore)
    }

    // MARK: - init / validation

    @Test
    func initPrefillsEmailFromThePendingRequest() {
        #expect(viewModel.email == "new@home.dev")
    }

    @Test
    func initLeavesEmailBlankWithoutAPendingRequest() async {
        let emptyStore = RegistrationStore(
            service: StubRegistrationService(),
            persistence: InMemoryRegistrationPersistence()
        )
        await emptyStore.load()

        let viewModel = RegisterViewModel(sessionStore: store, registrationStore: emptyStore)

        #expect(viewModel.email.isEmpty)
    }

    @Test
    func canSubmitWhenEmailValidAndPasswordsMatch() {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"

        #expect(viewModel.canSubmit)
        #expect(!viewModel.showPasswordMismatch)
    }

    @Test
    func canSubmitFalseWhenPasswordsMismatch() {
        viewModel.password = "secret"
        viewModel.confirmPassword = "different"

        #expect(!viewModel.canSubmit)
        #expect(viewModel.showPasswordMismatch)
    }

    @Test
    func canSubmitFalseWhenEmailInvalid() {
        viewModel.email = "not-an-email"
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"

        #expect(!viewModel.canSubmit)
    }

    @Test
    func canSubmitFalseWhenPasswordEmpty() {
        #expect(!viewModel.canSubmit)
    }

    // MARK: - register()

    @Test
    func registerOnSuccessCallsServiceAndReturnsTrue() async {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"

        let succeeded = await viewModel.register()

        #expect(succeeded)
        #expect(service.registerCalls.count == 1)
        #expect(service.registerCalls.first?.email == "new@home.dev")
        #expect(service.registerCalls.first?.password == "secret")
        #expect(viewModel.errorMessage == nil)
    }

    @Test
    func registerOnSuccessDropsThePendingRequest() async throws {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"

        await viewModel.register()

        #expect(registrationStore.state == .absent)
        #expect(try registrationPersistence.load() == nil)
    }

    @Test
    func registerOnFailureSetsErrorMessageAndReturnsFalse() async {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"
        service.registerResult = .failure(AuthError.emailAlreadyTaken)

        let succeeded = await viewModel.register()

        #expect(!succeeded)
        #expect(viewModel.errorMessage == "An account for this email already exists")
    }

    @Test
    func registerOnFailureKeepsThePendingRequest() async {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"
        service.registerResult = .failure(AuthError.emailAlreadyTaken)

        await viewModel.register()

        #expect(registrationStore.hasPendingRequest)
    }

    @Test
    func registerWhenHubIsUnreachableShowsNoInternetConnection() async {
        viewModel.password = "secret"
        viewModel.confirmPassword = "secret"
        service.registerResult = .failure(HubAPIError.transport)

        let succeeded = await viewModel.register()

        #expect(!succeeded)
        #expect(viewModel.errorMessage == "No Internet connection")
    }

    @Test
    func registerWhenNotSubmittableDoesNotCallService() async {
        viewModel.password = "secret"
        viewModel.confirmPassword = "different"

        let succeeded = await viewModel.register()

        #expect(!succeeded)
        #expect(service.registerCalls.isEmpty)
    }
}
