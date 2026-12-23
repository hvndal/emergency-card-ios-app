import Foundation

/// The sentences read aloud to a stranger. Only curated glossary phrases and what the owner typed:
/// nothing is generated.
public enum SpokenCard {
    public static func sentences(for input: CardInput, language: String, glossary: GlossaryStore) -> [String] {
        func phrase(_ id: String) -> String? { glossary.term(.phrase, id: id, language: language)?.text }
        func label(_ id: String) -> String? { glossary.ui(id, language: language)?.text }
        func terms(_ section: GlossaryStore.Section, _ ids: [String]) -> [String] {
            ids.compactMap { glossary.term(section, id: $0, language: language)?.text }
        }
        var out: [String] = []

        let allergies = terms(.allergy, input.allergyIDs) + input.customAllergies
        if !allergies.isEmpty, let lead = phrase("severe_allergy") {
            out.append("\(lead): \(allergies.joined(separator: ", "))")
        }
        if let blood = input.bloodType, !blood.isEmpty, let lead = label("blood_type") {
            out.append("\(lead): \(spokenBloodType(blood))")
        }
        let conditions = terms(.condition, input.conditionIDs) + input.customConditions
        if !conditions.isEmpty, let lead = label("conditions") {
            out.append("\(lead): \(conditions.joined(separator: ", "))")
        }
        if let phone = input.contactPhone, !phone.isEmpty, let lead = phrase("call_contact") {
            out.append("\(lead): \([input.contactName, spokenDigits(phone)].compactMap { $0 }.joined(separator: ", "))")
        }
        return out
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
        phone.filter { $0.isNumber || $0 == "+" }.map(String.init).joined(separator: " ")
    }

    /// A true minus sign is read as "minus"; a hyphen often is not read at all.
    public static func spokenBloodType(_ blood: String) -> String {
        blood.replacingOccurrences(of: "-", with: " \u{2212}").replacingOccurrences(of: "+", with: " +")
    }
}
