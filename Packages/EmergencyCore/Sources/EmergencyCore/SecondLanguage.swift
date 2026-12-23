import Foundation

/// Which second language a card can offer, and the usual one for a destination.
public enum SecondLanguage {
    private static let byRegion: [String: String] = [
        "JP": "ja", "KR": "ko", "CN": "zh-Hans", "TW": "zh-Hant", "HK": "zh-Hant", "MO": "zh-Hant",
        "DE": "de", "AT": "de", "CH": "de", "FR": "fr", "IT": "it", "NL": "nl", "BE": "nl", "PL": "pl", "TR": "tr",
        "ES": "es", "MX": "es", "AR": "es", "CO": "es", "CL": "es", "PE": "es", "VE": "es", "EC": "es",
        "GT": "es", "CU": "es", "BO": "es", "DO": "es", "HN": "es", "PY": "es", "SV": "es", "NI": "es",
        "CR": "es", "PA": "es", "UY": "es", "BR": "pt-BR", "PT": "pt-PT", "AO": "pt-PT", "MZ": "pt-PT",
        "DK": "da", "NO": "no", "SE": "sv", "FI": "fi", "IL": "he", "IN": "hi",
        "SA": "ar", "AE": "ar", "EG": "ar", "QA": "ar", "KW": "ar", "OM": "ar", "BH": "ar", "JO": "ar",
        "LB": "ar", "MA": "ar", "DZ": "ar", "TN": "ar", "IQ": "ar", "LY": "ar", "SD": "ar", "YE": "ar",
    ]

    public static func suggested(forRegion region: String) -> String? {
        byRegion[EmergencyNumberDirectory.canonicalRegion(region)]
    }

    /// Glossary languages other than the owner's own. When `reviewedOnly` (release builds), only
    /// languages a medical translator has signed off.
    public static func options(home: String, glossary: GlossaryStore, reviewedOnly: Bool) -> [String] {
        let homeKey = glossary.candidates(for: home).first { glossary.languages.contains($0) } ?? "en"
        return glossary.languages.filter { code in
            guard code != homeKey, !(homeKey.hasPrefix("en") && code.hasPrefix("en")) else { return false }
            return !reviewedOnly || glossary.reviewedLanguages.contains(code)
        }
    }
}
