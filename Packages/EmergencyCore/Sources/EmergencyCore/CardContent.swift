import Foundation

/// Everything the card renders, as plain values, so it is testable and never touches SwiftData.
public struct CardInput: Sendable, Equatable {
    public var homeLanguage: String
    public var destinationLanguage: String?
    public var region: String?
    public var bloodType: String?
    public var allergyIDs: [String]
    public var customAllergies: [String]
    public var conditionIDs: [String]
    public var customConditions: [String]
    public var medications: [TriageSnapshot.Medication]
    public var contactName: String?
    public var contactPhone: String?
    public var isOrganDonor: Bool
    /// The owner's free-text notes, exactly as typed.
    public var notes: String?
    /// A machine translation of `notes` that the owner explicitly confirmed, and its language.
    public var confirmedNoteTranslation: String?
    public var confirmedNoteTranslationLanguage: String?

    public init(homeLanguage: String, destinationLanguage: String? = nil, region: String? = nil,
                bloodType: String? = nil, allergyIDs: [String] = [], customAllergies: [String] = [],
                conditionIDs: [String] = [], customConditions: [String] = [],
                medications: [TriageSnapshot.Medication] = [], contactName: String? = nil,
                contactPhone: String? = nil, isOrganDonor: Bool = false, notes: String? = nil,
                confirmedNoteTranslation: String? = nil, confirmedNoteTranslationLanguage: String? = nil) {
        self.homeLanguage = homeLanguage; self.destinationLanguage = destinationLanguage; self.region = region
        self.bloodType = bloodType; self.allergyIDs = allergyIDs; self.customAllergies = customAllergies
        self.conditionIDs = conditionIDs; self.customConditions = customConditions; self.medications = medications
        self.contactName = contactName; self.contactPhone = contactPhone; self.isOrganDonor = isOrganDonor
        self.notes = notes; self.confirmedNoteTranslation = confirmedNoteTranslation
        self.confirmedNoteTranslationLanguage = confirmedNoteTranslationLanguage
    }
}

public struct LocalizedText: Sendable, Equatable {
    /// Destination language (large) on a dual card, the owner's language on a single-language card.
    public let primary: String
    /// Owner's language caption. nil on single-language cards, or when identical to `primary`.
    public let secondary: String?
    /// True when this text is not translator-verified: an English fallback, an unreviewed language pack
    /// on a dual card, or free text the app never translates. The card shows a visible "draft" marker.
    public let isDraft: Bool
}

public struct CardContent: Sendable, Equatable {
    public struct NumberChip: Sendable, Equatable, Identifiable {
        public let number: String
        public let label: LocalizedText
        public var id: String { number }
    }

    public let plan: DualScriptPlan
    public let numbers: [NumberChip]
    public let allergyHeader: LocalizedText
    public let allergies: [LocalizedText]
    public let bloodHeader: LocalizedText
    public let bloodType: String?
    public let conditionHeader: LocalizedText
    public let conditions: [LocalizedText]
    public let medicationHeader: LocalizedText
    public let medications: [String]
    public let contactHeader: LocalizedText
    public let contactName: String?
    public let contactPhone: String?
    public let donor: LocalizedText?
    public let notesHeader: LocalizedText
    /// The notes, in the destination language when the owner confirmed a translation into it.
    public let notes: LocalizedText?
    /// "Machine translation" in the owner's language, when `notes` is one.
    public let notesTranslationMarker: String?

    public var usesDraftText: Bool {
        let all = [allergyHeader, bloodHeader, conditionHeader, medicationHeader, contactHeader]
            + allergies + conditions + numbers.map(\.label) + (donor.map { [$0] } ?? [])
            + (notes.map { [notesHeader, $0] } ?? [])
        return all.contains { $0.isDraft }
    }

    /// Which blocks have anything to show, in card order. Empty blocks are skipped by the layout.
    public var presentBlocks: [CardBlockID] {
        var ids: [CardBlockID] = []
        if !numbers.isEmpty { ids.append(.numbers) }
        if !allergies.isEmpty { ids.append(.allergies) }
        if bloodType != nil { ids.append(.bloodType) }
        if !conditions.isEmpty { ids.append(.conditions) }
        if !medications.isEmpty { ids.append(.medications) }
        if contactPhone != nil || contactName != nil { ids.append(.contact) }
        if notes != nil { ids.append(.notes) }
        if donor != nil { ids.append(.donor) }
        return ids
    }
}

extension CardContent {
    /// What VoiceOver reads for the card picture: every block, labelled, in card order.
    public var accessibilitySummary: String {
        func line(_ label: LocalizedText, _ values: [String]) -> String? {
            values.isEmpty ? nil : "\(label.primary): \(values.joined(separator: ", "))"
        }
        let contact = [contactName, contactPhone.map(SpokenCard.spokenDigits)].compactMap { $0 }.filter { !$0.isEmpty }
        let parts: [String?] = numbers.map { "\($0.label.primary): \($0.number)" } + [
            line(allergyHeader, allergies.map(\.primary)),
            line(bloodHeader, bloodType.map { [SpokenCard.spokenBloodType($0)] } ?? []),
            line(conditionHeader, conditions.map(\.primary)),
            line(medicationHeader, medications),
            line(contactHeader, contact),
            line(notesHeader, notes.map { [$0.primary] } ?? []),
            donor?.primary,
        ]
        return parts.compactMap { $0 }.joined(separator: ". ")
    }
}

public enum CardContentBuilder {
    public static func make(_ input: CardInput, glossary: GlossaryStore,
                            directory: EmergencyNumberDirectory?) -> CardContent {
        let primaryLang = input.destinationLanguage ?? input.homeLanguage
        let plan = DualScriptPlan(destination: primaryLang, home: input.homeLanguage)

        func localized(_ section: GlossaryStore.Section, _ id: String) -> LocalizedText? {
            guard let p = glossary.term(section, id: id, language: primaryLang) else { return nil }
            var secondary: String?
            var secondaryDraft = false
            if plan.isDual, let h = glossary.term(section, id: id, language: input.homeLanguage) {
                secondary = h.text == p.text ? nil : h.text
                secondaryDraft = h.isFallback
            }
            let shown = plan.isDual ? p.text : glossary.cardText(section, id: id, language: primaryLang) ?? p.text
            return LocalizedText(primary: shown, secondary: secondary,
                                 isDraft: p.isFallback || (plan.isDual && !p.isReviewed) || secondaryDraft)
        }
        func header(_ id: String) -> LocalizedText {
            localized(.ui, id) ?? LocalizedText(primary: id, secondary: nil, isDraft: true)
        }
        func custom(_ text: String) -> LocalizedText {
            // Free text is shown exactly as typed. On a dual card it is untranslated, so flag it.
            LocalizedText(primary: text, secondary: nil, isDraft: plan.isDual)
        }
        /// Picked terms first, then typed ones. A typed copy of a picked term (as shown, in the owner's
        /// language or in English) is dropped; picked terms only collapse when they would look identical.
        func items(_ section: GlossaryStore.Section, ids: [String], typed: [String]) -> [LocalizedText] {
            var picked: [LocalizedText] = []
            var shown = Set<String>()
            var aliases = Set<String>()
            for id in ids {
                guard let item = localized(section, id), shown.insert(item.primary.lowercased()).inserted else { continue }
                picked.append(item)
                for language in [input.homeLanguage, "en"] {
                    if let name = glossary.term(section, id: id, language: language)?.text {
                        aliases.insert(name.lowercased())
                    }
                }
            }
            var taken = shown.union(aliases)
            return picked + typed.filter { taken.insert($0.lowercased()).inserted }.map(custom)
        }

        var chips: [CardContent.NumberChip] = []
        if let region = input.region, let dir = directory {
            for group in dir.headerGroups(forRegion: region) {
                let labels = group.services.compactMap { service -> LocalizedText? in
                    let key = service == .general ? "emergency" : service.rawValue
                    return localized(.ui, key)
                }
                guard !labels.isEmpty else { continue }
                let primary = labels.map(\.primary).joined(separator: " · ")
                let secondaryParts = labels.compactMap(\.secondary)
                chips.append(.init(number: group.number,
                                   label: LocalizedText(primary: primary,
                                                        secondary: secondaryParts.isEmpty ? nil : secondaryParts.joined(separator: " · "),
                                                        isDraft: labels.contains { $0.isDraft })))
            }
        }

        let allergies = items(.allergy, ids: input.allergyIDs, typed: input.customAllergies)
        let conditions = items(.condition, ids: input.conditionIDs, typed: input.customConditions)

        let meds = input.medications.map(\.displayName)

        let blood = input.bloodType.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
        let phone = input.contactPhone.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
        let name = input.contactName.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }

        let typed = input.notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var notes: LocalizedText?
        var marker: String?
        if !typed.isEmpty {
            if plan.isDual, let translated = input.confirmedNoteTranslation, !translated.isEmpty,
               input.confirmedNoteTranslationLanguage == primaryLang {
                notes = LocalizedText(primary: translated, secondary: typed, isDraft: false)
                marker = glossary.ui("machine_translated", language: input.homeLanguage)?.text
            } else {
                notes = custom(typed)
            }
        }

        return CardContent(plan: plan, numbers: chips,
                           allergyHeader: header("severe_allergies"), allergies: allergies,
                           bloodHeader: header("blood_type"), bloodType: blood,
                           conditionHeader: header("conditions"), conditions: conditions,
                           medicationHeader: header("medications"), medications: meds,
                           contactHeader: header("emergency_contact"),
                           contactName: name, contactPhone: phone,
                           donor: input.isOrganDonor ? localized(.ui, "organ_donor") : nil,
                           notesHeader: header("notes"), notes: notes, notesTranslationMarker: marker)
    }
}
