import Foundation
import SwiftData
import EmergencyCore

/// One person's card ("Me — Tokyo Trip", "Mom — India").
@Model
final class Profile {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var ownerName: String
    var relationship: String
    var sortIndex: Int

    // Languages / destination
    var homeLanguage: String            // BCP-47, e.g. "en-GB"
    var destinationLanguage: String?    // nil = single-language card
    var destinationRegion: String?      // ISO 3166-1 alpha-2, e.g. "JP"
    var themeRaw: String
    var faceRaw: String = CardFace.standard.rawValue

    // Critical fields. IDs point at medical_glossary.json so translations are curated, never generated.
    var bloodType: String?
    var isOrganDonor: Bool
    var directiveNote: String?
    var dateOfBirth: Date?
    var allergyIDs: [String]
    var customAllergies: [String]
    var conditionIDs: [String]
    var customConditions: [String]

    // Free text. A destination-language draft is only stored after the user explicitly confirms it.
    var customNotes: String
    var confirmedNoteTranslation: String?
    var confirmedNoteTranslationLanguage: String?

    // ICE contact
    var contactName: String?
    var contactPhone: String?
    var contactRelationship: String?

    @Relationship(deleteRule: .cascade, inverse: \MedicationItem.profile)
    var medications: [MedicationItem] = []

    var createdAt: Date
    var lastEditedAt: Date
    /// Set when the user taps "Still accurate" on the 6-month nudge.
    var lastConfirmedAccurateAt: Date?

    init(displayName: String,
         ownerName: String = "",
         relationship: String = "Me",
         homeLanguage: String = Locale.current.identifier(.bcp47),
         sortIndex: Int = 0,
         theme: CardThemeID = .oledObsidian) {
        self.id = UUID()
        self.displayName = displayName
        self.ownerName = ownerName
        self.relationship = relationship
        self.sortIndex = sortIndex
        self.homeLanguage = homeLanguage
        self.destinationLanguage = nil
        self.destinationRegion = nil
        self.themeRaw = theme.rawValue
        self.bloodType = nil
        self.isOrganDonor = false
        self.directiveNote = nil
        self.dateOfBirth = nil
        self.allergyIDs = []
        self.customAllergies = []
        self.conditionIDs = []
        self.customConditions = []
        self.customNotes = ""
        self.confirmedNoteTranslation = nil
        self.confirmedNoteTranslationLanguage = nil
        self.contactName = nil
        self.contactPhone = nil
        self.contactRelationship = nil
        let now = Date()
        self.createdAt = now
        self.lastEditedAt = now
        self.lastConfirmedAccurateAt = nil
    }

    var theme: CardThemeID {
        get { CardThemeID(rawValue: themeRaw) ?? .oledObsidian }
        set { themeRaw = newValue.rawValue }
    }

    var face: CardFace {
        get { CardFace(rawValue: faceRaw) ?? .standard }
        set { faceRaw = newValue.rawValue }
    }

    var isDualLanguage: Bool { destinationLanguage != nil }

    /// The date the 6-month "Still accurate?" reminder counts from: the last edit or confirmation.
    var freshnessAnchor: Date { max(lastEditedAt, lastConfirmedAccurateAt ?? .distantPast) }

    func touch() { lastEditedAt = Date() }
}
