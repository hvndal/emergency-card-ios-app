import AppIntents

/// The one place the app can be opened to from outside: the card.
enum CardDestination: String, AppEnum {
    case card

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Emergency card"
    static let caseDisplayRepresentations: [CardDestination: DisplayRepresentation] = [.card: "Emergency card"]
}

/// Used by the Control Center / Lock Screen control and by Siri Shortcuts. An `OpenIntent` opens the app
/// on every iOS version the app supports.
struct OpenCardIntent: OpenIntent {
    static let title: LocalizedStringResource = "Show emergency card"
    static let description = IntentDescription("Open your emergency card.")

    @Parameter(title: "Emergency card")
    var target: CardDestination

    init() {}

    init(target: CardDestination) {
        self.target = target
    }

    func perform() async throws -> some IntentResult { .result() }
}
