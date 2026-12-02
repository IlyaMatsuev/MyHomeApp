import Testing
@testable import MyHomeApp

struct ScenarioErrorTests {
    @Test
    func notFoundSaysTheScenarioIsGone() {
        #expect(ScenarioError.text(for: HubAPIError.notFound) == "This scenario does not exist anymore. Try refreshing the page")
    }

    @Test
    func conflictSaysTheScenarioClashesWithAnother() {
        #expect(ScenarioError.text(for: HubAPIError.conflict) == "This scenario conflicts with an existing one")
    }
}
