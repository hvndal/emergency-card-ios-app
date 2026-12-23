import AppIntents

/// "Hey Siri, show my Emergency Card", and the Action button.
struct EmergencyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenCardIntent(target: .card),
                    phrases: ["Show my \(.applicationName)", "Open my \(.applicationName)"],
                    shortTitle: "Show emergency card",
                    systemImageName: "cross.case.fill")
    }
}
