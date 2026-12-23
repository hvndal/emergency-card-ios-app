import Foundation
import EmergencyCore

/// Product safety rule: a second language is only offered (and exported) once a native medical
/// translator has signed it off in `reviewedLanguages`. Debug builds bypass this so the design can be
/// previewed with the draft data, except in demo runs: store screenshots must show the app as it ships.
enum ReleaseGate {
    static var reviewedOnly: Bool {
        #if DEBUG
        DemoData.isRequested && !ProcessInfo.processInfo.arguments.contains("--demo-second-language")
        #else
        true
        #endif
    }

    static func isShippable(language: String, glossary: GlossaryStore) -> Bool {
        guard reviewedOnly else { return true }
        let normalized = language.replacingOccurrences(of: "_", with: "-")
        let base = normalized.split(separator: "-").first.map(String.init) ?? normalized
        return glossary.reviewedLanguages.contains(normalized) || glossary.reviewedLanguages.contains(base)
    }
}
