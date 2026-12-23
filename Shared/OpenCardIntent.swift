import AppIntents
import Observation

/// The one place the app can be opened to from outside: the card.
enum CardDestination: String, AppEnum {
    case card

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Emergency card"
    static let caseDisplayRepresentations: [CardDestination: DisplayRepresentation] = [.card: "Emergency card"]
}

/// Tells the running app to go back to the card. The app watches `requests`.
@MainActor @Observable
final class CardRouter {
    static let shared = CardRouter()
    private(set) var requests = 0
    func showCard() { requests += 1 }
}

/// Used by the Control Center / Lock Screen control and by Siri Shortcuts. An `OpenIntent` opens the app
/// on every iOS version the app supports, and runs in the app's process.
struct OpenCardIntent: OpenIntent {
    static let title: LocalizedStringResource = "Show emergency card"
    static let description = IntentDescription("Open your emergency card.")

    @Parameter(title: "Emergency card")
    var target: CardDestination

    init() {}

    init(target: CardDestination) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        CardRouter.shared.showCard()
        return .result()
    }
}
