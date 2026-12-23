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
    /// The same name is a different medicine in another country (Benadryl, Flomax): no generic name is added.
    public let variesByMarket: Bool

    public var id: String { INNIndex.normalize(brand) }

    /// "Paracetamol (Acetaminophen)"
    public var displayName: String {
        guard let alt else { return inn }
        return "\(inn) (\(alt))"
    }

    enum CodingKeys: String, CodingKey { case brand, inn, alt, combo, controlled, ambiguous, variesByMarket }

    public init(brand: String, inn: String, alt: String? = nil, combo: Bool = false,
                controlled: Bool = false, ambiguous: Bool = false, variesByMarket: Bool = false) {
        self.brand = brand; self.inn = inn; self.alt = alt
        self.combo = combo; self.controlled = controlled; self.ambiguous = ambiguous
        self.variesByMarket = variesByMarket
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        brand = try c.decode(String.self, forKey: .brand)
        inn = try c.decode(String.self, forKey: .inn)
        alt = try c.decodeIfPresent(String.self, forKey: .alt)
        combo = try c.decodeIfPresent(Bool.self, forKey: .combo) ?? false
        controlled = try c.decodeIfPresent(Bool.self, forKey: .controlled) ?? false
        ambiguous = try c.decodeIfPresent(Bool.self, forKey: .ambiguous) ?? false
        variesByMarket = try c.decodeIfPresent(Bool.self, forKey: .variesByMarket) ?? false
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
    /// Every ingredient name, without a final "e" so that "Pseudoephedrin" and "amlodipino" match.
    private let ingredientStems: Set<String>
    /// "unreviewed" until a pharmacist signs the dataset off. UI must show a draft notice while unreviewed.
    public let reviewStatus: String
    public var count: Int { byKey.count }

    public init(entries: [DrugEntry], reviewStatus: String = "unreviewed") {
        var map: [String: DrugEntry] = [:]
        for e in entries { map[INNIndex.normalize(e.brand)] = e }
        self.byKey = map
        self.orderedKeys = map.keys.sorted()
        let ingredients = entries.flatMap { [$0.inn, $0.alt ?? ""] }.flatMap { $0.split(separator: "+") }
            .map { INNIndex.normalize(String($0)) } + INNIndex.otherActives
        self.ingredientStems = Set(ingredients.filter { $0.count >= 5 && !INNIndex.excipients.contains($0) }
            .map { $0.hasSuffix("e") ? String($0.dropLast()) : $0 })
        self.reviewStatus = reviewStatus
    }

    public init(data: Data) throws {
        let set = try JSONDecoder().decode(INNDataset.self, from: data)
        self.init(entries: set.entries, reviewStatus: set.reviewStatus)
    }

    public static func bundled() throws -> INNIndex {
        try INNIndex(data: CoreResources.data(named: "inn_drugs"))
    }

    /// Without case, accents or full-width forms (a Japanese or Chinese keyboard's "Ｔｙｌｅｎｏｌ" and "＋").
    private static func folded(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: nil)
    }

    /// Lowercase, diacritics folded, letters only: "Toprol-XL" -> "toprolxl", "Z-Pak" -> "zpak".
    public static func normalize(_ text: String) -> String {
        String(folded(text).filter { $0.isLetter })
    }

    /// Words in the typed text, split on anything that is not a letter, so doses ("500mg", "20 mg") drop out.
    private static func tokens(_ text: String) -> [String] {
        folded(text).split(whereSeparator: { !$0.isLetter }).map(String.init)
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

    /// What to save when the owner picks `entry` for the text they typed or a scanned line. The generic name
    /// is only attached when nothing in the text hints at another ingredient: "Tylenol 3", "Tylenol PM" or
    /// "Advil Cold & Sinus" are saved exactly as written, without one.
    public func resolve(_ entry: DrugEntry, for text: String) -> (name: String, inn: String?) {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let brand = Self.normalize(entry.brand)
        let letters = Self.normalize(typed)
        let generic = entry.variesByMarket ? nil : entry.displayName
        // Still typing the name ("Lo" picked as Lomotil): keep the full brand name.
        if typed.isEmpty || (!letters.isEmpty && letters != brand && brand.hasPrefix(letters)
                             && !typed.contains(where: \.isNumber)) {
            return (entry.brand, generic)
        }
        // Dulcolax in a gel capsule is the docusate softener, not bisacodyl.
        let softener = brand == "dulcolax"
            && Self.tokens(typed).contains { ["gel", "gels", "softgel", "softgels", "gelcaps", "liquigels"].contains($0) }
        return (typed, !softener && Self.onlyDose(besides: entry, in: typed) ? generic : nil)
    }

    /// The same for a scanned box: words seen anywhere else on it ("PM", "+ codeine") count too.
    public func resolve(_ entry: DrugEntry, for text: String, alsoSeen: some Sequence<String>)
        -> (name: String, inn: String?) {
        let pick = resolve(entry, for: text)
        return alsoSeen.contains { suggestsMore(than: entry, in: $0) } ? (pick.name, nil) : pick
    }

    /// True when a line on a box points past a single-ingredient medicine: another ingredient or version.
    public func suggestsMore(than entry: DrugEntry, in line: String) -> Bool {
        !entry.combo && (Self.hintsAtAnotherIngredient(line) || names(line, otherThan: entry))
    }

    private static let otherIngredientWords: Set<String> = [
        "+", "pm", "plus", "extra", "cold", "flu", "sinus", "night", "nighttime", "codeine", "codein", "codeina",
        "caffeine", "cafeine", "cafeina", "coffein", "d", "hct", "hctz", "comp", "duo",
        "dm", "dual", "congestion", "decongestant", "rhume", "grippe", "compositum", "composto", "compuesto",
        "complex", "koffein", "kodein", "amlo", "anlo", "softener",
    ]

    /// Words on a pack that point at a second ingredient or another version of a brand.
    static func hintsAtAnotherIngredient(_ text: String) -> Bool {
        // "d'ibuprofène" is French grammar, not a "-D" version.
        let list = words(of: text.replacingOccurrences(of: #"d['’]"#, with: " ", options: [.regularExpression, .caseInsensitive]))
        return list.indices.contains { i in
            let word = list[i].word
            guard otherIngredientWords.contains(word) else { return false }
            let before = i > 0 ? list[i - 1].word : "", after = i + 1 < list.count ? list[i + 1].word : ""
            switch word {
            case "extra": return !["strength", "dose", "doses"].contains(after)   // "Extra Strength"
            case "night", "cold": return !["at", "every", "each", "per", "the", "a", "in"].contains(before)
            default: return true
            }
        }
    }

    /// Actives a box may name that the brand data doesn't list on their own.
    private static let otherActives = ["phenylephrine", "dextromethorphan", "hydrochlorothiazide", "metamizol",
                                       "chlorphenamin", "doxylamine", "dihydrocodeine", "guaifenesin", "brompheniramine",
                                       "triprolidine", "famotidine", "naproxen"]
    /// Also common as inactive ingredients of a tablet.
    private static let excipients: Set<String> = ["polyethyleneglycol", "macrogol", "docusatesodium", "potassiumchloride"]

    /// True when a line spells out an active ingredient that is not this medicine's own.
    private func names(_ line: String, otherThan entry: DrugEntry) -> Bool {
        let own = Self.normalize(entry.inn + (entry.alt ?? ""))
        let words = Self.tokens(line)
        return words.indices.contains { start in
            let run = words[start...].prefix(4).joined()
            return run.indices.dropFirst(4).contains { end in
                let part = String(run[...end])
                return ingredientStems.contains(part) && !own.contains(part)
            }
        }
    }

    private static let massUnits: Set<String> = ["mg", "mcg", "µg", "μg", "ug", "g", "iu", "ui", "unit", "units",
                                                 "u", "mmol", "meq", "%", "microgram", "micrograms", "milligram",
                                                 "milligrams", "gram", "grams", "мг", "мкг"]
    private static let volumeUnits: Set<String> = ["ml", "l"]
    private static let timeUnits: Set<String> = ["h", "hr", "hrs", "hour", "hours"]
    /// What one strength can be given per: "mcg/dose", "mg/day".
    private static let perDose: Set<String> = ["dose", "actuation", "puff", "spray", "inhalation", "tab", "tablet", "day"]
    /// How a medicine is packed: a number before one of these counts items and is not a strength.
    private static let packWords: Set<String> = [
        "tablet", "tablets", "tab", "tabs", "capsule", "capsules", "cap", "caps", "caplet", "caplets", "softgel",
        "softgels", "gelcaps", "gels", "liquigels", "pill", "pills", "pen",
    ]
    /// Words that say how much, how it is released or how it is held, not what is inside.
    private static let neutralWords: Set<String> = packWords.union([
        "liqui", "film", "coated", "oral", "daily", "once", "twice", "weekly", "morning", "xr", "xl", "sr", "er",
        "cr", "la", "mr", "ec", "odt", "jr", "junior", "kwikpen", "flexpen", "flextouch", "solostar", "penfill",
        "inhaler", "evohaler", "accuhaler", "diskus", "turbuhaler", "respimat", "hfa",
    ])

    /// Arabic, Persian and Devanagari digits read like ASCII ones; "²" or "½" are not digits.
    private static func decimalDigit(_ character: Character) -> Character? {
        guard character.unicodeScalars.count == 1,
              character.unicodeScalars.first?.properties.generalCategory == .decimalNumber,
              let value = character.wholeNumberValue else { return nil }
        return Character(String(value))
    }

    /// Letters and figures, plus the signs that can join a second ingredient ("+", "&", "/", "➕").
    private static func words(of text: String) -> [(word: String, isNumber: Bool)] {
        var out: [(word: String, isNumber: Bool)] = []
        var current = "", numeric = false
        func flush() {
            guard !current.isEmpty else { return }
            // "500," in a list is 500.
            while numeric, let last = current.last, last == "." || last == "," { current.removeLast() }
            if numeric, current == "000", let last = out.last, last.isNumber, last.word.count <= 3 {
                out[out.count - 1].word += current          // "1 000" is one figure
            } else {
                out.append((current, numeric))
            }
            current = ""
        }
        for character in folded(text) {
            if character.isLetter {
                if numeric { flush() }
                numeric = false
                current.append(character)
            } else if let digit = decimalDigit(character) {
                if !numeric { flush() }
                numeric = true
                current.append(digit)
            } else if numeric, !current.isEmpty, ".,٫٬".contains(character) {
                current.append(character == "٫" ? "." : character == "٬" ? "," : character)
            } else {
                flush()
                if character == "×" {
                    out.append(("x", false))
                } else if "%/+#&*".contains(character) || character.isNumber
                            || (character.isSymbol && !"®©™℠".contains(character)) {
                    out.append((String(character), false))
                }
            }
        }
        flush()
        return out
    }

    /// "2,5" is 2.5; "1,000" and "1.000" are a thousand.
    private static func figure(_ word: String) -> (value: Double, decimal: Bool)? {
        let parts = word.split(whereSeparator: { $0 == "." || $0 == "," })
        if parts.count > 1, parts[0].count <= 3, parts.dropFirst().allSatisfy({ $0 == "000" }) {
            return Double(parts.joined()).map { ($0, false) }
        }
        return Double(word.replacingOccurrences(of: ",", with: ".")).map { ($0, parts.count > 1) }
    }

    /// True when the words around the brand can only be a dose, a pack size or a description. A single-ingredient
    /// medicine gets one strength: a second one ("300/30", "500 mg 30 mg") means something else is in it.
    private static func onlyDose(besides entry: DrugEntry, in text: String) -> Bool {
        var rest = words(of: text)
        let brand = normalize(entry.brand)
        // Cut out the brand itself: the first run of words that spells it.
        var span: Range<Int>?
        for start in rest.indices where span == nil {
            var joined = "", end = start
            while end < rest.count, !rest[end].isNumber, joined.count < brand.count {
                joined += rest[end].word
                end += 1
                if joined == brand { span = start..<end; break }
            }
        }
        guard let span else { return false }
        rest.removeSubrange(span)
        let afterBrand = span.lowerBound

        let ingredients = Set((tokens(entry.inn) + tokens(entry.alt ?? "")))
        let insulin = ingredients.contains("insulin")
        let severalStrengths = entry.combo || insulin
        func word(_ i: Int) -> String? { i >= 0 && i < rest.count && !rest[i].isNumber ? rest[i].word : nil }
        func isNumber(_ i: Int) -> Bool { i >= 0 && i < rest.count && rest[i].isNumber }
        func packFollows(_ i: Int) -> Bool {     // "30 film-coated tablets"
            var next = i
            while let w = word(next), w == "film" || w == "coated" { next += 1 }
            return word(next).map(packWords.contains) ?? false
        }

        // "Tylenol with Codeine #3" or "No. 3" is how that combination is written.
        if ingredients.contains("codeine") {
            var at = afterBrand
            if word(at) == "#" || word(at) == "no" { at += 1 }
            if isNumber(at), let mark = figure(rest[at].word), !mark.decimal, (1...4).contains(mark.value),
               !massUnits.contains(word(at + 1) ?? "") {
                rest.removeSubrange(afterBrand...at)
            }
        }

        var strengths = 0
        var measured = false        // the last figure had a unit, so "/dose" or "/5 ml" may follow it
        var index = 0
        while index < rest.count {
            let item = rest[index]
            if item.isNumber {
                guard let number = figure(item.word) else { return false }
                let following = word(index + 1), preceding = word(index - 1)
                // 1 to 4 straight after the name marks codeine versions ("Tylenol 3"), unless it has a unit.
                if index == afterBrand, number.value < 5, !number.decimal, !massUnits.contains(following ?? ""),
                   !volumeUnits.contains(following ?? ""), !(severalStrengths && following == "/") {
                    return false
                }
                measured = false
                if let following, massUnits.contains(following) {
                    strengths += 1
                    measured = true
                    index += 2
                } else if let following, volumeUnits.contains(following)
                            || (timeUnits.contains(following) && number.value <= 24 && !number.decimal) {
                    index += 2                       // a volume, or "8 hour"
                } else if packFollows(index + 1) || following == "x" || preceding == "x" || preceding == "qty" {
                    index += 1                       // "30 tablets", "2 x daily", "x 30", "Qty 30"
                } else if let preceding, preceding == "#" || preceding == "*" || packWords.contains(preceding),
                          number.value >= 10, !number.decimal {
                    index += 1                       // "#30", "Tablets 28"
                } else {
                    // On its own, a strength without its unit. Whole numbers from 1 to 4 never are.
                    guard number.decimal || following == "/" || number.value >= 5 else { return false }
                    strengths += 1
                    index += 1
                }
            } else if item.word == "/" {
                let after = word(index + 1) ?? ""
                if measured, volumeUnits.contains(after) || timeUnits.contains(after) || perDose.contains(after) {
                    index += 2                       // "mcg/h", "mcg/dose"
                } else if measured, isNumber(index + 1), let unit = word(index + 2),
                          let per = figure(rest[index + 1].word),
                          volumeUnits.contains(unit) || (timeUnits.contains(unit) && per.value <= 24 && !per.decimal) {
                    index += 3                       // "mg/5 ml"
                } else {
                    // A second strength ("875/125 mg"): only a combination or an insulin mix has one.
                    guard severalStrengths, isNumber(index + 1) else { return false }
                    index += 2                       // the second figure can be small: "160/4.5"
                    if massUnits.contains(word(index) ?? "") { index += 1; measured = true }
                }
            } else if item.word == "+" {
                guard entry.combo else { return false }
                index += 1
            } else if item.word == "x" {
                guard isNumber(index - 1) || isNumber(index + 1) else { return false }
                index += 1
            } else if item.word == "#" || item.word == "*" || item.word == "qty" {
                // Only as the mark of a pack size; "#3" is a codeine version.
                guard isNumber(index + 1), item.word == "qty" || (figure(rest[index + 1].word)?.value ?? 0) >= 10
                else { return false }
                index += 1
            } else if (item.word == "extra" || item.word == "regular"), word(index + 1) == "strength" {
                index += 2
            } else if insulin, item.word == "u", isNumber(index + 1) {
                index += 2                           // "U-100", the insulin's concentration
            } else {
                // A unit or a letter on its own ("Micardis H") is not a dose.
                guard neutralWords.contains(item.word) || ingredients.contains(item.word)
                        || (insulin && ["r", "n", "nph", "mix"].contains(item.word))
                else { return false }
                index += 1
            }
        }
        return severalStrengths || strengths <= 1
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
