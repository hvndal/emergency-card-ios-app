import Foundation
import EmergencyCore

extension Profile {
    /// Plain values for the card engine. Never hands SwiftData objects to the layout or export code.
    var cardInput: CardInput {
        CardInput(homeLanguage: homeLanguage,
                  destinationLanguage: destinationLanguage,
                  region: destinationRegion,
                  bloodType: bloodType,
                  allergyIDs: allergyIDs, customAllergies: customAllergies,
                  conditionIDs: conditionIDs, customConditions: customConditions,
                  medications: medications.sorted { $0.name < $1.name }
                      .map { TriageSnapshot.Medication(name: $0.name, inn: $0.confirmedINN) },
                  contactName: contactName, contactPhone: contactPhone,
                  isOrganDonor: isOrganDonor,
                  notes: customNotes, confirmedNoteTranslation: confirmedNoteTranslation,
                  confirmedNoteTranslationLanguage: confirmedNoteTranslationLanguage)
    }

    /// Safe triage subset for the QR card, the NFC tag, widgets and the Watch. QR text is English because
    /// it is read by responders anywhere, and English glossary terms are the curated source.
    /// Deliberately omits date of birth, address, passport and insurance IDs: the snapshot has no such fields.
    func triageSnapshot(glossary: GlossaryStore) -> TriageSnapshot {
        func english(_ section: GlossaryStore.Section, _ ids: [String], custom: [String]) -> [String] {
            var seen = Set<String>()
            return (ids.compactMap { glossary.term(section, id: $0, language: "en")?.text } + custom)
                .filter { seen.insert($0.lowercased()).inserted }
        }
        return TriageSnapshot(
            profileID: id, title: displayName, bloodType: bloodType,
            allergies: english(.allergy, allergyIDs, custom: customAllergies),
            conditions: english(.condition, conditionIDs, custom: customConditions),
            medications: cardInput.medications,
            contactName: contactName, contactPhone: contactPhone,
            destinationRegion: destinationRegion, isOrganDonor: isOrganDonor,
            hasDirective: !(directiveNote ?? "").isEmpty, updatedAt: lastEditedAt,
            notes: customNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : customNotes)
    }
}

#if DEBUG
enum SampleData {
    /// The Japan trip from the design file. Preview and simulator only.
    static let japanTrip = CardInput(
        homeLanguage: "en-GB", destinationLanguage: "ja", region: "JP", bloodType: "O+",
        allergyIDs: ["penicillin"], customAllergies: ["Peanuts"], conditionIDs: ["type1_diabetes"],
        medications: [.init(name: "Lantus", inn: "Insulin glargine")],
        contactName: "Sam", contactPhone: "+44 7700 900123", isOrganDonor: true)
}
#endif
