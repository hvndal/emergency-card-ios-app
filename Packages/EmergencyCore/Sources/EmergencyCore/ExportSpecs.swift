import Foundation

/// ISO/IEC 7810 ID-1 card (credit-card size).
public enum CR80 {
    public static let widthMM = 85.6
    public static let heightMM = 53.98
    public static let cornerRadiusMM = 3.18
    public static let bleedMM = 3.0

    public static func points(fromMM mm: Double) -> Double { mm * 72.0 / 25.4 }
    public static func pixels(fromMM mm: Double, dpi: Double) -> Int { Int((mm / 25.4 * dpi).rounded()) }

    public static var widthPoints: Double { points(fromMM: widthMM) }
    public static var heightPoints: Double { points(fromMM: heightMM) }

    /// Fold-to-fit sheet: front on top, back below, one fold line between them, cut marks at the corners.
    /// Folding along the line puts the two faces back to back so the finished card is double-sided.
    public static func foldSheetPoints(marginMM: Double = 10) -> (width: Double, height: Double) {
        (points(fromMM: widthMM + 2 * marginMM), points(fromMM: 2 * heightMM + 2 * marginMM))
    }
}

/// Builds the plain-text payload for the offline QR card and the NFC tag. Plain text so ANY camera app can
/// read it without installing anything. It only ever reads fields that already live in `TriageSnapshot`,
/// and that struct is guarded by a test so no passport, address or insurance ID can be added to it.
public enum QRPayloadBuilder {
    public struct Result: Sendable, Equatable {
        public let text: String
        public let byteCount: Int
        public let droppedFields: [String]
        /// Fields kept but cut short. Only notes are ever shortened.
        public let truncatedFields: [String]
        /// True when allergies + blood type alone exceed the budget (never silently truncated).
        public let overBudget: Bool
    }

    /// 480 bytes keeps the QR at a low version number, which scans reliably when printed small.
    public static let defaultByteBudget = 480
    /// A shortened note keeps at least this much text, or it is left off instead.
    static let shortestNote = 40

    public static func build(from s: TriageSnapshot, byteBudget: Int = defaultByteBudget) -> Result {
        struct Line { let key: String; let text: String; let droppable: Bool }

        var lines: [Line] = [Line(key: "header", text: "EMERGENCY MEDICAL INFO", droppable: false)]
        if let b = s.bloodType, !b.isEmpty { lines.append(Line(key: "blood", text: "BLOOD: \(clean(b))", droppable: false)) }
        if !s.allergies.isEmpty {
            lines.append(Line(key: "allergies", text: "ALLERGIES: " + s.allergies.map(clean).joined(separator: "; "), droppable: false))
        }
        if !s.conditions.isEmpty {
            lines.append(Line(key: "conditions", text: "CONDITIONS: " + s.conditions.map(clean).joined(separator: "; "), droppable: true))
        }
        if !s.medications.isEmpty {
            let meds = s.medications.map { TriageSnapshot.Medication(name: clean($0.name), inn: $0.inn.map(clean)).displayName }
            lines.append(Line(key: "medications", text: "MEDS: " + meds.joined(separator: "; "), droppable: true))
        }
        let phone = s.contactPhone.map(clean) ?? ""
        let who = s.contactName.map(clean) ?? ""
        if !phone.isEmpty || !who.isEmpty {
            // The number comes first: after an Arabic or Hebrew name its digit groups would display reversed.
            let contact = phone.isEmpty ? who : who.isEmpty ? phone : "\(phone) (\(who))"
            lines.append(Line(key: "contact", text: "CONTACT: " + contact, droppable: true))
        }
        if s.isOrganDonor { lines.append(Line(key: "donor", text: "ORGAN DONOR: YES", droppable: true)) }
        let note = s.notes.map(clean) ?? ""
        if !note.isEmpty { lines.append(Line(key: "notes", text: "NOTES: \(note)", droppable: true)) }

        func render(_ l: [Line]) -> String { l.map(\.text).joined(separator: "\n") }
        func bytes(_ t: String) -> Int { t.utf8.count }

        var current = lines
        var dropped: [String] = []
        var truncated: [String] = []
        // Notes go first: shortened while something useful still fits, else left off like the rest.
        if bytes(render(current)) > byteBudget, let index = current.firstIndex(where: { $0.key == "notes" }) {
            let room = byteBudget - bytes(render(current.filter { $0.key != "notes" })) - 1
            let lead = "NOTES: ", ellipsis = "…"
            if room >= bytes(lead) + shortestNote {
                let kept = wholeSentences(of: note, in: excerpt(of: note, maxBytes: room - bytes(lead) - bytes(ellipsis)))
                if bytes(kept) >= shortestNote / 2 {
                    current[index] = Line(key: "notes", text: lead + kept + ellipsis, droppable: true)
                    truncated.append("notes")
                }
            }
        }
        // Drop order: notes, donor, medications, conditions, contact.
        for key in ["notes", "donor", "medications", "conditions", "contact"] where bytes(render(current)) > byteBudget {
            if let index = current.firstIndex(where: { $0.key == key && $0.droppable }) {
                current.remove(at: index)
                dropped.append(key)
                truncated.removeAll { $0 == key }
            }
        }
        let text = render(current)
        return Result(text: text, byteCount: bytes(text), droppedFields: dropped, truncatedFields: truncated,
                      overBudget: bytes(text) > byteBudget)
    }

    /// `cut` (a start of `note`) taken back to the end of its last sentence or clause, or "" if it holds none:
    /// "10 mg once a week" must never be left as "10 mg".
    static func wholeSentences(of note: String, in cut: String) -> String {
        var index = cut.endIndex
        while index > cut.startIndex {
            let last = cut.index(before: index)
            let next = note.utf8.index(note.utf8.startIndex, offsetBy: cut[..<index].utf8.count)
            if "。！？；".contains(cut[last])
                || (".!?;؟।".contains(cut[last]) && (next == note.endIndex || note[next].isWhitespace)) {
                return String(cut[..<index])
            }
            index = last
        }
        return ""
    }

    /// The start of a note in at most `maxBytes` of UTF-8, ending where the cut can't mislead: not inside a word
    /// or a number, and not on a dose, range, ratio or time whose other half was cut off ("Take 15 mg" never
    /// becomes "Take 1", nor "5-10 mg" "5-").
    static func excerpt(of note: String, maxBytes: Int) -> String {
        var end = note.startIndex
        var used = 0
        while end < note.endIndex {
            used += String(note[end]).utf8.count
            if used > maxBytes { break }
            note.formIndex(after: &end)
        }
        if end == note.endIndex { return note }
        while end > note.startIndex, !canBreak(note[note.index(before: end)], note[end]) {
            note.formIndex(before: &end)
        }
        var kept = note[..<end]
        // A cut inside text written without spaces may split a unit ("15ミリ|グラム"): take the whole dose off.
        let stops = "。、，；！？;!?"
        if let last = kept.last, !last.isWhitespace, !note[end].isWhitespace, !stops.contains(last),
           let figure = kept.suffix(6).lastIndex(where: \.isNumber),
           !kept[figure...].contains(where: { $0.isWhitespace || stops.contains($0) }) {
            kept = kept[..<figure]
        }
        let joiners = "-‐–—−－/／:：×~〜～٫", separators = ".,．٬"
        while true {
            while let last = kept.last,
                  last.isWhitespace || last.isNumber || joiners.contains(last) || separators.contains(last) {
                // A full stop or comma that ends a sentence stays; only figures are taken off.
                if separators.contains(last), kept.dropLast().last?.isNumber != true { break }
                kept = kept.dropLast()
            }
            // The "to" of "5 to 10 mg" or the "x" of "2 x 500 mg" goes too.
            let words = kept.split(whereSeparator: \.isWhitespace)
            guard words.count >= 2, let word = words.last, word.count <= 3, words[words.count - 2].contains(where: \.isNumber),
                  note[kept.endIndex...].first(where: { !$0.isWhitespace })?.isNumber == true else { break }
            kept = kept[..<word.startIndex]
        }
        return kept.trimmingCharacters(in: .whitespaces)
    }

    /// Text may be cut between these two: at a space, or beside a character of a script written without spaces.
    private static func canBreak(_ before: Character, _ after: Character) -> Bool {
        if before.isWhitespace || after.isWhitespace { return true }
        return [before, after].contains { character in
            guard let scalar = character.unicodeScalars.first else { return false }
            switch scalar.value {
            case 0x0E00...0x0E7F, 0x3000...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF,
                 0xFF00...0xFF0F, 0xFF1A...0xFF20, 0x20000...0x3FFFF: return true
            default: return false
            }
        }
    }

    /// One line of plain text. Line breaks become "; " (so "5" and "10 mg" on two lines can't read as
    /// "510 mg"); other control and direction marks go, but the joiners some scripts need stay.
    static func clean(_ value: String) -> String {
        value.split(whereSeparator: { $0.isNewline || $0 == "\t" })
            .map { part in
                String(String.UnicodeScalarView(part.unicodeScalars.filter { scalar in
                    switch scalar.properties.generalCategory {
                    case .control, .format: scalar == "\u{200C}" || scalar == "\u{200D}"
                    default: true
                    }
                })).trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }
            .joined(separator: "; ")
    }

    /// The QR/NFC field that carries a card block. Numbers, allergies and blood type are never dropped.
    static func fieldKey(for block: CardBlockID) -> String? {
        switch block {
        case .conditions: "conditions"
        case .medications: "medications"
        case .contact: "contact"
        case .notes: "notes"
        case .donor: "donor"
        case .numbers, .allergies, .bloodType: nil
        }
    }

    /// Of these card blocks, the ones the code doesn't hold in full.
    public static func missing(_ blocks: [CardBlockID], from result: Result) -> [CardBlockID] {
        blocks.filter { block in
            guard let key = fieldKey(for: block) else { return false }
            return result.overBudget || result.droppedFields.contains(key) || result.truncatedFields.contains(key)
        }
    }
}
