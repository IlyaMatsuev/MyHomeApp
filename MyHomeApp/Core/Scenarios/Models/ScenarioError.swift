enum ScenarioError {
    static func text(for error: Error) -> String {
        HubError.text(
            for: error,
            notFound: "This scenario does not exist anymore. Try refreshing the page",
            conflict: "This scenario conflicts with an existing one"
        )
    }
}
