import Foundation

/// A curated glossary lookup result. Medical terms are never machine-generated at runtime.
public struct GlossaryTerm: Sendable, Equatable {
    public let text: String
    /// The glossary language the text actually came from ("en" when the wanted language is missing).
    public let language: String
    /// True when the wanted language was missing and an English fallback was used.
    public let isFallback: Bool
    /// True only when a native medical translator has signed this language off (`reviewedLanguages`).
    public let isReviewed: Bool
}

public struct GlossaryStore: Sendable {
    private struct Dataset: Decodable {
        let reviewedLanguages: [String]
        let locales: [String]
        let localeFallback: [String: String]
        let rtl: [String]
        let overrides: [String: [String: String]]
        let ui: [String: [String: String]]
        let phrases: [String: [String: String]]
        let allergies: [String: [String: String]]
        let conditions: [String: [String: String]]
    }

    private let data: Dataset
    public let reviewedLanguages: Set<String>
    public let rtlLanguages: Set<String>
    /// Base glossary languages (the four English variants share "en").
    public var languages: [String] {
        data.locales.filter { !$0.hasPrefix("en-") }.reduce(into: ["en"]) { if !$0.contains($1) { $0.append($1) } }
    }

    public enum Section: Sendable { case ui, phrase, allergy, condition }

    public init(data: Data) throws {
        self.data = try JSONDecoder().decode(Dataset.self, from: data)
        reviewedLanguages = Set(self.data.reviewedLanguages)
        rtlLanguages = Set(self.data.rtl)
    }

    public static func bundled() throws -> GlossaryStore {
        try GlossaryStore(data: CoreResources.data(named: "medical_glossary"))
    }

    /// Ordered lookup keys for a requested language: exact, regional override target, script-normalised,
    /// base language, then English. "nb"/"nn" use the glossary's "no"; zh regions map to Hans/Hant.
    public func candidates(for code: String) -> [String] {
        let norm = code.replacingOccurrences(of: "_", with: "-")
        let lower = norm.lowercased()
        var out: [String] = [norm]
        if let mapped = data.localeFallback[norm] { out.append(mapped) }
        let parts = lower.split(separator: "-").map(String.init)
        let lang = parts.first ?? lower
        let rest = Set(parts.dropFirst())
        switch lang {
        case "zh":
            let traditional = rest.contains("hant") || rest.contains("tw") || rest.contains("hk") || rest.contains("mo")
            out.append(traditional ? "zh-Hant" : "zh-Hans")
        case "nb", "nn", "no": out.append("no")
        case "pt":
            out.append(rest.contains("pt") ? "pt-PT" : "pt-BR")
        default: out.append(lang)
        }
        out.append("en")
        var seen = Set<String>()
        return out.filter { seen.insert($0).inserted }
    }

    public func term(_ section: Section, id: String, language: String) -> GlossaryTerm? {
        let table: [String: [String: String]]
        switch section {
        case .ui: table = data.ui
        case .phrase: table = data.phrases
        case .allergy: table = data.allergies
        case .condition: table = data.conditions
        }
        guard let entry = table[id] else { return nil }
        let norm = language.replacingOccurrences(of: "_", with: "-")

        // Regional wording first (e.g. en-GB "Blood Group").
        if section == .ui, let override = data.overrides[norm]?[id] {
            return GlossaryTerm(text: override, language: norm, isFallback: false,
                                isReviewed: reviewedLanguages.contains(baseCode(norm)))
        }
        for key in candidates(for: language) {
            if let text = entry[key] {
                let isEnglishFallback = key == "en" && baseCode(norm) != "en"
                return GlossaryTerm(text: text, language: key, isFallback: isEnglishFallback,
                                    isReviewed: !isEnglishFallback && reviewedLanguages.contains(baseCode(key)))
            }
        }
        return nil
    }

    /// A curated term as a single-language card shows it. Until a translator signs a language off, the English
    /// original sits beside an allergy or condition, so a wrong translation can't stand alone in an emergency.
    public func cardText(_ section: Section, id: String, language: String) -> String? {
        guard let local = term(section, id: id, language: language) else { return nil }
        guard section == .allergy || section == .condition, !local.isReviewed, local.language != "en",
              let english = term(section, id: id, language: "en")?.text,
              english.caseInsensitiveCompare(local.text) != .orderedSame
        else { return local.text }
        return "\(local.text) (\(english))"
    }

    /// Picked and typed terms for widgets, the Watch, the QR code and tags. `full` is as the card shows them, with
    /// the English original beside an unreviewed term; `short` is in the owner's language alone, for places with
    /// no room. A typed copy of a picked term is dropped, in any of `aliasLanguages`.
    public func summary(_ section: Section, ids: [String], typed: [String], language: String,
                        aliasLanguages: [String] = []) -> (full: [String], short: [String]) {
        var full: [String] = [], short: [String] = []
        var picked = Set<String>(), shortSeen = Set<String>(), aliases = Set<String>()
        for id in ids {
            guard let text = cardText(section, id: id, language: language),
                  picked.insert(text.lowercased()).inserted else { continue }
            full.append(text)
            let local = term(section, id: id, language: language)?.text ?? text
            if shortSeen.insert(local.lowercased()).inserted { short.append(local) }
            for code in [language, "en"] + aliasLanguages {
                if let name = term(section, id: id, language: code)?.text { aliases.insert(name.lowercased()) }
            }
        }
        var taken = picked.union(aliases)
        for item in typed where taken.insert(item.lowercased()).inserted {
            full.append(item)
            short.append(item)
        }
        return (full, short)
    }

    /// All glossary IDs in a section, sorted, for pickers.
    public func ids(_ section: Section) -> [String] {
        switch section {
        case .ui: data.ui.keys.sorted()
        case .phrase: data.phrases.keys.sorted()
        case .allergy: data.allergies.keys.sorted()
        case .condition: data.conditions.keys.sorted()
        }
    }

    public func ui(_ id: String, language: String) -> GlossaryTerm? { term(.ui, id: id, language: language) }

    public func isRTL(_ language: String) -> Bool { LanguageDirection.direction(of: language) == .rightToLeft }

    private func baseCode(_ code: String) -> String {
        let c = code.replacingOccurrences(of: "_", with: "-")
        return data.reviewedLanguages.contains(c) ? c : (c.split(separator: "-").first.map(String.init) ?? c)
    }
}
