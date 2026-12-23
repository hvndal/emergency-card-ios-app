import Foundation

/// One sentence to read aloud, and the language whose voice should say it.
public struct SpokenLine: Sendable, Equatable {
    public let text: String
    public let language: String
}

/// The sentences read aloud to a stranger. Only curated glossary phrases and what the owner typed:
/// nothing is generated.
public enum SpokenCard {
    public static func lines(for input: CardInput, language: String, glossary: GlossaryStore) -> [SpokenLine] {
        func phrase(_ id: String) -> String? { glossary.term(.phrase, id: id, language: language)?.text }
        func label(_ id: String) -> String? { glossary.ui(id, language: language)?.text }
        func terms(_ section: GlossaryStore.Section, _ ids: [String]) -> [String] {
            ids.compactMap { glossary.cardText(section, id: $0, language: language) }
        }
        var out: [SpokenLine] = []
        func say(_ lead: String?, _ values: [String]) {
            guard let lead, !values.isEmpty else { return }
            out.append(SpokenLine(text: "\(lead): \(values.joined(separator: ", "))", language: language))
        }

        say(phrase("severe_allergy"), terms(.allergy, input.allergyIDs) + input.customAllergies)
        say(label("blood_type"), [input.bloodType].compactMap { $0 }.filter { !$0.isEmpty }.map(spokenBloodType))
        say(label("conditions"), terms(.condition, input.conditionIDs) + input.customConditions)
        say(label("medications"), input.medications.map(\.displayName))

        let notes = input.notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !notes.isEmpty, let lead = label("notes") {
            if let translated = input.confirmedNoteTranslation, !translated.isEmpty,
               input.confirmedNoteTranslationLanguage == language {
                say(lead, [translated])
            } else if base(input.homeLanguage) == base(language) {
                say(lead, [notes])
            } else {
                // Typed in the owner's language, so it is read with that voice.
                out.append(SpokenLine(text: lead, language: language))
                out.append(SpokenLine(text: notes, language: input.homeLanguage))
            }
        }

        let name = input.contactName?.trimmingCharacters(in: .whitespaces) ?? ""
        if let phone = input.contactPhone, !phone.isEmpty {
            say(phrase("call_contact"), [name, spokenDigits(phone)].filter { !$0.isEmpty })
        } else if !name.isEmpty {
            say(label("emergency_contact"), [name])
        }
        return out
    }

    private static func base(_ code: String) -> String {
        code.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-").first.map(String.init) ?? code
    }

    /// BCP-47 code of a system voice for a glossary or locale code.
    public static func voiceLanguage(for code: String) -> String {
        let norm = code.replacingOccurrences(of: "_", with: "-")
        let base = norm.split(separator: "-").first.map { $0.lowercased() } ?? norm
        switch base {
        case "en": return norm.contains("-") ? norm : "en-US"
        case "zh": return norm.lowercased().contains("hant") || norm.hasSuffix("TW") || norm.hasSuffix("HK") ? "zh-TW" : "zh-CN"
        case "pt": return norm.hasSuffix("PT") ? "pt-PT" : "pt-BR"
        case "no", "nb", "nn": return "nb-NO"
        case "ar": return "ar-001"
        default:
            let voices = ["de": "de-DE", "fr": "fr-FR", "es": "es-ES", "it": "it-IT", "nl": "nl-NL", "pl": "pl-PL",
                          "tr": "tr-TR", "ja": "ja-JP", "ko": "ko-KR", "da": "da-DK", "sv": "sv-SE", "fi": "fi-FI",
                          "he": "he-IL", "hi": "hi-IN"]
            return voices[base] ?? norm
        }
    }

    /// Digit by digit, so "7700" is not read as "seven thousand seven hundred".
    public static func spokenDigits(_ phone: String) -> String {
        PhoneNumber.dialable(phone).map(String.init).joined(separator: " ")
    }

    /// A true minus sign is read as "minus"; a hyphen often is not read at all.
    public static func spokenBloodType(_ blood: String) -> String {
        blood.replacingOccurrences(of: "-", with: " \u{2212}").replacingOccurrences(of: "+", with: " +")
    }
}
