enum ScenarioError: HubEntityError {
    static let notFound = "This scenario does not exist anymore. Try refreshing the page"
    static let conflict = "This scenario conflicts with an existing one"
}
