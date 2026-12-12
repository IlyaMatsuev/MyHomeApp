import Testing
@testable import MyHomeApp

/// Push navigation for the signed-out flow: which routes each intent puts on the stack.
@MainActor
struct LoginRouterTests {
    private let router = LoginRouter()

    @Test
    func startsOnLogin() {
        #expect(router.path.isEmpty)
    }

    // MARK: - Access request

    @Test
    func requestingAccessPushesAnEmptyRequestForm() {
        router.requestAccess()

        #expect(router.path == [.newRegistrationRequest(email: "", comment: "")])
    }

    @Test
    func openingTheRequestPushesItsStatus() {
        router.openRequest()

        #expect(router.path == [.registrationRequestStatus])
    }

    @Test
    func showingTheSubmittedRequestReplacesTheFormWithItsStatus() {
        router.requestAccess()

        router.showSubmittedRequest()

        #expect(router.path == [.registrationRequestStatus])
    }

    @Test
    func resubmittingPushesAFormSeededFromTheRequest() {
        let request = RegistrationRequest.fixture(email: "new@home.dev", requesterComment: "Hi", status: .rejected)
        router.openRequest()

        router.resubmit(from: request)

        let expected: [LoginRouter.Route] = [
            .registrationRequestStatus,
            .newRegistrationRequest(email: "new@home.dev", comment: "Hi"),
        ]
        #expect(router.path == expected)
    }

    @Test
    func resubmittingARequestWithoutACommentSeedsAnEmptyComment() {
        let request = RegistrationRequest.fixture(email: "new@home.dev", requesterComment: nil, status: .cancelled)

        router.resubmit(from: request)

        #expect(router.path == [.newRegistrationRequest(email: "new@home.dev", comment: "")])
    }

    @Test
    func dismissingReturnsToLogin() {
        router.openRequest()

        router.dismiss()

        #expect(router.path.isEmpty)
    }

    // MARK: - Registration

    @Test
    func registeringPushesTheRegisterScreenOnTopOfTheCurrentRoute() {
        router.openRequest()

        router.register()

        #expect(router.path == [.registrationRequestStatus, .register])
    }

    @Test
    func finishingRegistrationReturnsToLogin() {
        router.openRequest()
        router.register()

        router.finishRegistration()

        #expect(router.path.isEmpty)
    }
}
