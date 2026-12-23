import Testing
import Foundation
@testable import EmergencyCore

@Suite struct CardContentTests {
    let glossary = try! GlossaryStore.bundled()
    let directory = try! EmergencyNumberDirectory.bundled()

    func japanTrip() -> CardInput {
        CardInput(homeLanguage: "en-GB", destinationLanguage: "ja", region: "JP", bloodType: "O+",
                  allergyIDs: ["penicillin"], customAllergies: ["Peanuts"],
                  conditionIDs: ["type1_diabetes"], medications: [.init(name: "Lantus", inn: "Insulin glargine")],
                  contactName: "Sam", contactPhone: "+44 7700 900123", isOrganDonor: true)
    }

    @Test func dualCardPutsDestinationLanguageFirstAndHomeAsCaption() {
        let c = CardContentBuilder.make(japanTrip(), glossary: glossary, directory: directory)
        #expect(c.plan.isDual && c.plan.primaryScript == .cjkJapanese)
        #expect(c.bloodHeader.primary == "血液型" && c.bloodHeader.secondary == "Blood Group")
        #expect(c.allergyHeader.primary == "重度のアレルギー" && c.allergyHeader.secondary == "Severe Allergies")
        #expect(c.donor?.primary == "臓器提供者")
    }

    @Test func japanNumbersAreAmbulanceAndPoliceWithBothLanguages() {
        let c = CardContentBuilder.make(japanTrip(), glossary: glossary, directory: directory)
        #expect(c.numbers.map(\.number) == ["119", "110"])
        #expect(c.numbers[0].label.primary == "救急車" && c.numbers[0].label.secondary == "Ambulance")
        #expect(c.numbers[1].label.primary == "警察" && c.numbers[1].label.secondary == "Police")
    }

    @Test func untranslatedAndUnreviewedTextIsFlaggedAsDraft() {
        let c = CardContentBuilder.make(japanTrip(), glossary: glossary, directory: directory)
        #expect(c.usesDraftText, "no language is translator-reviewed yet")
        let peanuts = c.allergies.first { $0.primary == "Peanuts" }
        #expect(peanuts?.isDraft == true, "free text is never auto-translated")
        #expect(c.allergies.first?.secondary == "Penicillin")
        #expect(c.allergies.first?.isDraft == true, "machine drafts stay marked until a translator signs off")
    }

    @Test func singleLanguageEnglishCardHasNoDraftMarkersAndNoCaptions() {
        let input = CardInput(homeLanguage: "en-US", region: "US", bloodType: "A-", allergyIDs: ["penicillin"],
                              contactPhone: "555 0100")
        let c = CardContentBuilder.make(input, glossary: glossary, directory: directory)
        #expect(!c.plan.isDual)
        #expect(!c.usesDraftText)
        #expect(c.bloodHeader.secondary == nil && c.bloodHeader.primary == "Blood Type")
        #expect(c.numbers.map(\.number) == ["911"])
    }

    @Test func arabicDestinationIsRightToLeftWithEnglishCaption() {
        var input = japanTrip(); input.destinationLanguage = "ar"; input.region = "AE"
        let c = CardContentBuilder.make(input, glossary: glossary, directory: directory)
        #expect(c.plan.primaryDirection == .rightToLeft && c.plan.mixedDirection)
        #expect(c.bloodHeader.primary == "فصيلة الدم")
    }

    @Test func unknownIDsAreSkippedAndDuplicatesCollapse() {
        var input = japanTrip(); input.allergyIDs = ["penicillin", "nope"]; input.customAllergies = ["penicillin", "Peanuts"]
        let c = CardContentBuilder.make(input, glossary: glossary, directory: directory)
        let penicillin = glossary.term(.allergy, id: "penicillin", language: "ja")!.text
        #expect(c.allergies.map(\.primary) == [penicillin, "Peanuts"], "typed English copy of a picked term collapses")
    }

    @Test func accessibilitySummaryLabelsEveryBlock() {
        let c = CardContentBuilder.make(CardInput(homeLanguage: "en-US", region: "US", bloodType: "O-",
                                                  allergyIDs: ["latex"], contactName: "Sam", contactPhone: "555 0100",
                                                  notes: "Deaf in left ear"),
                                        glossary: glossary, directory: directory)
        let text = c.accessibilitySummary
        for expected in ["Police: 911", "Severe Allergies: Latex", "Blood Type: O \u{2212}",
                         "Emergency Contact: Sam, 5 5 5 0 1 0 0", "Notes: Deaf in left ear"] {
            #expect(text.contains(expected), "\(expected) missing from: \(text)")
        }
    }

    @Test func presentBlocksSkipEmptyOnes() {
        let bare = CardInput(homeLanguage: "en", bloodType: "  ", contactPhone: "")
        let c = CardContentBuilder.make(bare, glossary: glossary, directory: nil)
        #expect(c.presentBlocks.isEmpty)
        let full = CardContentBuilder.make(japanTrip(), glossary: glossary, directory: directory)
        #expect(full.presentBlocks == [.numbers, .allergies, .bloodType, .conditions, .medications, .contact, .donor])
    }

    @Test func aContactNameWithoutANumberStillShows() {
        let c = CardContentBuilder.make(CardInput(homeLanguage: "en", contactName: "Sam", contactPhone: " "),
                                        glossary: glossary, directory: nil)
        #expect(c.presentBlocks == [.contact] && c.contactPhone == nil && c.contactName == "Sam")
        #expect(c.accessibilitySummary.contains("Emergency Contact: Sam"))
    }

    @Test func draftedTermsInTheOwnersLanguageKeepTheEnglishBeside() throws {
        let german = try #require(glossary.term(.allergy, id: "peanuts", language: "de"))
        #expect(!german.isReviewed)
        let c = CardContentBuilder.make(CardInput(homeLanguage: "de-DE", allergyIDs: ["peanuts"]),
                                        glossary: glossary, directory: nil)
        #expect(c.allergies.map(\.primary) == ["\(german.text) (Peanuts)"])
        #expect(c.allergyHeader.primary == glossary.term(.ui, id: "severe_allergies", language: "de")?.text)
        let english = CardContentBuilder.make(CardInput(homeLanguage: "en-GB", allergyIDs: ["peanuts"]),
                                              glossary: glossary, directory: nil)
        #expect(english.allergies.map(\.primary) == ["Peanuts"])
    }

    @Test func phoneNumbersDialWithoutTheTrunkZero() {
        #expect(PhoneNumber.dialable("+44 (0)7700 900123") == "+447700900123")
        #expect(PhoneNumber.dialable("(020) 7946 0000") == "02079460000")
        #expect(PhoneNumber.dialable("+\u{0669}\u{0667}\u{0661} 50") == "+97150")
        #expect(PhoneNumber.dialable("\u{202D}+44 (0)7700 900123\u{202C}") == "+447700900123")
    }

    @Test func medicationShowsInnThenBrand() {
        let c = CardContentBuilder.make(japanTrip(), glossary: glossary, directory: directory)
        #expect(c.medications == ["Insulin glargine (Lantus)"])
    }

    @Test func unknownRegionGivesNoNumbersInsteadOfGuessing() {
        var input = japanTrip(); input.region = "ZZ"
        let c = CardContentBuilder.make(input, glossary: glossary, directory: directory)
        #expect(c.numbers.isEmpty && !c.presentBlocks.contains(.numbers))
    }
}
