import Foundation

public enum EmergencyCoreError: Error, Equatable {
    case resourceMissing(String)
}

/// One brand -> WHO INN mapping. Data is curated JSON, never generated at runtime.
public struct DrugEntry: Codable, Sendable, Hashable, Identifiable {
    public let brand: String
    /// WHO International Nonproprietary Name (combinations joined with " + ").
    public let inn: String
    /// Common alternative name used in another major market (e.g. Acetaminophen, Albuterol, Adrenaline).
    public let alt: String?
    public let combo: Bool
    /// Commonly controlled/restricted somewhere: UI should say "check rules before you travel".
    public let controlled: Bool
    /// Brand text can mean different formulations by country: UI must warn, not auto-trust.
    public let ambiguous: Bool

    public var id: String { INNIndex.normalize(brand) }

    /// "Paracetamol (Acetaminophen)"
    public var displayName: String {
        guard let alt else { return inn }
        return "\(inn) (\(alt))"
    }

    enum CodingKeys: String, CodingKey { case brand, inn, alt, combo, controlled, ambiguous }

    public init(brand: String, inn: String, alt: String? = nil,
                combo: Bool = false, controlled: Bool = false, ambiguous: Bool = false) {
        self.brand = brand; self.inn = inn; self.alt = alt
        self.combo = combo; self.controlled = controlled; self.ambiguous = ambiguous
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        brand = try c.decode(String.self, forKey: .brand)
        inn = try c.decode(String.self, forKey: .inn)
        alt = try c.decodeIfPresent(String.self, forKey: .alt)
        combo = try c.decodeIfPresent(Bool.self, forKey: .combo) ?? false
        controlled = try c.decodeIfPresent(Bool.self, forKey: .controlled) ?? false
        ambiguous = try c.decodeIfPresent(Bool.self, forKey: .ambiguous) ?? false
    }
}

struct INNDataset: Codable, Sendable {
    let schemaVersion: Int
    let reviewStatus: String
    let entries: [DrugEntry]
}

/// Offline brand -> INN index. Value type, immutable, Sendable.
public struct INNIndex: Sendable {
    private let byKey: [String: DrugEntry]
    private let orderedKeys: [String]
    /// "unreviewed" until a pharmacist signs the dataset off. UI must show a draft notice while unreviewed.
    public let reviewStatus: String
    public var count: Int { byKey.count }

    public init(entries: [DrugEntry], reviewStatus: String = "unreviewed") {
        var map: [String: DrugEntry] = [:]
        for e in entries { map[INNIndex.normalize(e.brand)] = e }
        self.byKey = map
        self.orderedKeys = map.keys.sorted()
        self.reviewStatus = reviewStatus
    }

    public init(data: Data) throws {
        let set = try JSONDecoder().decode(INNDataset.self, from: data)
        self.init(entries: set.entries, reviewStatus: set.reviewStatus)
    }

    public static func bundled() throws -> INNIndex {
        try INNIndex(data: CoreResources.data(named: "inn_drugs"))
    }

    /// Lowercase, diacritics folded, letters only: "Toprol-XL" -> "toprolxl", "Z-Pak" -> "zpak".
    public static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        return String(folded.filter { $0.isLetter })
    }

    /// Words in the typed text, split on anything that is not a letter, so doses ("500mg", "20 mg") drop out.
    private static func tokens(_ text: String) -> [String] {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
    }

    /// Exact brand match anywhere in the text, longest word-run first.
    /// "Tylenol 500 mg" -> Tylenol; "z pak" -> Z-Pak; "Plan B" -> Plan B.
    public func lookup(_ text: String) -> DrugEntry? {
        let words = Self.tokens(text)
        guard !words.isEmpty else { return nil }
        let maxRun = min(words.count, 4)
        for length in stride(from: maxRun, through: 1, by: -1) {
            for start in 0...(words.count - length) {
                let key = words[start..<(start + length)].joined()
                if let hit = byKey[key] { return hit }
            }
        }
        return nil
    }

    /// Instant chips while typing: exact hit first, then prefix matches on the brand being typed.
    public func suggestions(for text: String, limit: Int = 3) -> [DrugEntry] {
        guard limit > 0 else { return [] }
        var results: [DrugEntry] = []
        if let exact = lookup(text) { results.append(exact) }
        let typed = Self.tokens(text).prefix(3).joined()
        if typed.count >= 2 {
            for key in orderedKeys where key.hasPrefix(typed) {
                guard let entry = byKey[key], !results.contains(entry) else { continue }
                results.append(entry)
                if results.count >= limit { break }
            }
        }
        return Array(results.prefix(limit))
    }
}
