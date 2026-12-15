import Foundation
import Testing
@testable import MyHomeApp

@MainActor
struct SessionStoreTests {
    private let service: StubAuthService
    private let tokenPersistence: StubAuthTokenPersistence
    private let store: SessionStore

    init() {
        service = StubAuthService()
        tokenPersistence = StubAuthTokenPersistence()
        store = SessionStore(service: service, tokenPersistence: tokenPersistence)
    }

    // MARK: - init

    @Test
    func initialStateIsLoading() {
        #expect(store.state == .loading)
        #expect(store.session == nil)
    }

    // MARK: - load()

    @Test
    func loadWithPersistedTokenBecomesAuthenticated() async throws {
        let token = AuthToken.fixture(accessToken: "abc")
        tokenPersistence.loadResult = .success(token)

        await store.load()

        #expect(store.state == .authenticated(AuthSession(token: token)))
        let session = try #require(store.session)
        #expect(session.token == token)
    }

    @Test
    func loadWithNoPersistedTokenBecomesUnauthenticated() async {
        tokenPersistence.loadResult = .success(nil)

        await store.load()

        #expect(store.state == .unauthenticated)
        #expect(store.session == nil)
    }

    @Test
    func loadWhenAuthTokenPersistenceThrowsBecomesUnauthenticated() async {
        tokenPersistence.loadResult = .failure(KeychainItem.Failure(status: -1))

        await store.load()

        #expect(store.state == .unauthenticated)
        #expect(store.session == nil)
    }

    // MARK: - login()

    @Test
    func loginOnSuccessSavesTokenAndBecomesAuthenticated() async throws {
        let token = AuthToken.fixture(accessToken: "tok")
        service.loginResult = .success(token)

        try await store.login(email: "user@example.com", password: "password")

        #expect(store.state == .authenticated(AuthSession(token: token)))
        #expect(tokenPersistence.savedTokens == [token])
        #expect(service.loginCalls.count == 1)
        let loginCall = try #require(service.loginCalls.first)
        #expect(loginCall.email == "user@example.com")
        #expect(loginCall.password == "password")
    }

    @Test
    func loginOnFailureThrowsAndLeavesStateUnchanged() async {
        await store.load()
        #expect(store.state == .unauthenticated)
        service.loginResult = .failure(AuthError.invalidLoginCredentials)

        await #expect(throws: AuthError.invalidLoginCredentials) {
            try await store.login(email: "x@y.com", password: "nope")
        }

        #expect(store.state == .unauthenticated)
        #expect(tokenPersistence.savedTokens.isEmpty)
    }

    // MARK: - register()

    @Test
    func registerDelegatesToServiceWithoutChangingState() async throws {
        await store.load()
        #expect(store.state == .unauthenticated)

        try await store.register(email: "new@home.dev", password: "secret")

        #expect(service.registerCalls.count == 1)
        let call = try #require(service.registerCalls.first)
        #expect(call.email == "new@home.dev")
        #expect(call.password == "secret")
        #expect(store.state == .unauthenticated)
        #expect(tokenPersistence.savedTokens.isEmpty)
    }

    @Test
    func registerPropagatesServiceError() async {
        service.registerResult = .failure(AuthError.emailAlreadyTaken)

        await #expect(throws: AuthError.emailAlreadyTaken) {
            try await store.register(email: "dup@home.dev", password: "secret")
        }
    }

    // MARK: - refresh()

    @Test
    func refreshWhenUnauthenticatedReturnsFalseAndDoesNotCallService() async {
        await store.load()
        #expect(store.state == .unauthenticated)

        let succeeded = await store.refreshToken()

        #expect(!succeeded)
        #expect(service.refreshCalls.isEmpty)
        #expect(store.state == .unauthenticated)
    }

    @Test
    func refreshOnSuccessReturnsTrueAndSavesNewToken() async throws {
        let original = AuthToken.fixture(accessToken: "old-access", refreshToken: "old-refresh")
        tokenPersistence.loadResult = .success(original)
        await store.load()

        let renewed = AuthToken.fixture(accessToken: "new-access", refreshToken: "new-refresh")
        service.refreshResult = .success(renewed)

        let succeeded = await store.refreshToken()

        #expect(succeeded)
        #expect(service.refreshCalls == ["old-refresh"])
        #expect(tokenPersistence.savedTokens == [renewed])
        #expect(store.state == .authenticated(AuthSession(token: renewed)))
    }

    @Test
    func refreshOnSessionExpiredReturnsFalseClearsSessionAndBecomesUnauthenticated() async {
        let original = AuthToken.fixture(accessToken: "old", refreshToken: "expired-refresh")
        tokenPersistence.loadResult = .success(original)
        await store.load()
        service.refreshResult = .failure(AuthError.sessionExpired)

        let succeeded = await store.refreshToken()

        #expect(!succeeded)
        #expect(store.state == .unauthenticated)
        #expect(tokenPersistence.clearCallCount == 1)
    }

    @Test(arguments: [HubAPIError.transport, .tooManyRequests, .unexpected])
    func refreshOnHubErrorReturnsFalseAndPreservesSession(error: HubAPIError) async {
        let original = AuthToken.fixture(accessToken: "old", refreshToken: "refresh")
        tokenPersistence.loadResult = .success(original)
        await store.load()
        service.refreshResult = .failure(error)

        let succeeded = await store.refreshToken()

        #expect(!succeeded)
        #expect(store.state == .authenticated(AuthSession(token: original)))
        #expect(tokenPersistence.clearCallCount == 0)
    }

    // MARK: - refresh() — concurrent callers

    // Both tasks are main-actor jobs queued before the shared refresh, so the second always joins it.
    @Test
    func concurrentRefreshesShareOneServiceCall() async {
        let original = AuthToken.fixture(accessToken: "old-access", refreshToken: "old-refresh")
        tokenPersistence.loadResult = .success(original)
        await store.load()
        let renewed = AuthToken.fixture(accessToken: "new-access", refreshToken: "new-refresh")
        service.refreshResult = .success(renewed)

        let first = Task { await store.refreshToken() }
        let second = Task { await store.refreshToken() }
        let results = [await first.value, await second.value]

        #expect(results == [true, true])
        #expect(service.refreshCalls == ["old-refresh"])
        #expect(tokenPersistence.savedTokens == [renewed])
        #expect(store.state == .authenticated(AuthSession(token: renewed)))
    }

    @Test
    func concurrentRefreshesOnSessionExpiredAllReturnFalseAndClearSessionOnce() async {
        tokenPersistence.loadResult = .success(.fixture(refreshToken: "expired-refresh"))
        await store.load()
        service.refreshResult = .failure(AuthError.sessionExpired)

        let first = Task { await store.refreshToken() }
        let second = Task { await store.refreshToken() }
        let results = [await first.value, await second.value]

        #expect(results == [false, false])
        #expect(service.refreshCalls == ["expired-refresh"])
        #expect(tokenPersistence.clearCallCount == 1)
        #expect(store.state == .unauthenticated)
    }

    @Test
    func refreshAfterPreviousRefreshFinishedCallsServiceAgain() async {
        tokenPersistence.loadResult = .success(.fixture(refreshToken: "first-refresh"))
        await store.load()
        service.refreshResult = .success(.fixture(refreshToken: "second-refresh"))
        _ = await store.refreshToken()

        let succeeded = await store.refreshToken()

        #expect(succeeded)
        #expect(service.refreshCalls == ["first-refresh", "second-refresh"])
    }
}
