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

/// Builds the plain-text payload for the offline QR card. Plain text so ANY camera app can read it
/// without installing anything. It only ever reads fields that already live in `TriageSnapshot`,
/// and that struct is guarded by a test so no passport, address or insurance ID can be added to it.
public enum QRPayloadBuilder {
    public struct Result: Sendable, Equatable {
        public let text: String
        public let byteCount: Int
        public let droppedFields: [String]
        /// True when allergies + blood type alone exceed the budget (never silently truncated).
        public let overBudget: Bool
    }

    /// 480 bytes keeps the QR at a low version number, which scans reliably when printed small.
    public static let defaultByteBudget = 480
    static let maxFieldLength = 90

    public static func build(from s: TriageSnapshot, byteBudget: Int = defaultByteBudget) -> Result {
        struct Line { let key: String; let text: String; let droppable: Bool }

        func clean(_ v: String) -> String {
            let stripped = v.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
            let flat = String(String.UnicodeScalarView(stripped)).trimmingCharacters(in: .whitespaces)
            return flat.count > maxFieldLength ? String(flat.prefix(maxFieldLength - 1)) + "…" : flat
        }

        var lines: [Line] = [Line(key: "header", text: "EMERGENCY MEDICAL INFO", droppable: false)]
        if let b = s.bloodType, !b.isEmpty { lines.append(Line(key: "blood", text: "BLOOD: \(clean(b))", droppable: false)) }
        if !s.allergies.isEmpty {
            lines.append(Line(key: "allergies", text: "ALLERGIES: " + s.allergies.map(clean).joined(separator: "; "), droppable: false))
        }
        if !s.conditions.isEmpty {
            lines.append(Line(key: "conditions", text: "CONDITIONS: " + s.conditions.map(clean).joined(separator: "; "), droppable: true))
        }
        if !s.medications.isEmpty {
            let meds = s.medications.map { m -> String in
                if let inn = m.inn, !inn.isEmpty, inn.lowercased() != m.name.lowercased() { return "\(clean(inn)) (\(clean(m.name)))" }
                return clean(m.name)
            }
            lines.append(Line(key: "medications", text: "MEDS: " + meds.joined(separator: "; "), droppable: true))
        }
        if let phone = s.contactPhone, !phone.isEmpty {
            let who = (s.contactName).map(clean) ?? ""
            lines.append(Line(key: "contact", text: "CONTACT: " + (who.isEmpty ? "" : who + " ") + clean(phone), droppable: true))
        }
        if s.isOrganDonor { lines.append(Line(key: "donor", text: "ORGAN DONOR: YES", droppable: true)) }
        if let note = s.notes.map(clean), !note.isEmpty { lines.append(Line(key: "notes", text: "NOTES: \(note)", droppable: true)) }

        // Drop order: notes, donor, medications, conditions, contact.
        let dropOrder = ["notes", "donor", "medications", "conditions", "contact"]
        var dropped: [String] = []
        func render(_ l: [Line]) -> String { l.map(\.text).joined(separator: "\n") }
        func bytes(_ t: String) -> Int { t.utf8.count }

        var current = lines
        for key in dropOrder where bytes(render(current)) > byteBudget {
            if let idx = current.firstIndex(where: { $0.key == key && $0.droppable }) {
                current.remove(at: idx); dropped.append(key)
            }
        }
        let text = render(current)
        return Result(text: text, byteCount: bytes(text), droppedFields: dropped, overBudget: bytes(text) > byteBudget)
    }
}
