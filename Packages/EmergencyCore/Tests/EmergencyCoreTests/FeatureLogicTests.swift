import Testing
import Foundation
@testable import EmergencyCore

@Suite struct FreshnessTests {
    var utc: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    func day(_ y: Int, _ m: Int, _ d: Int) -> Date { utc.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }

    @Test func dueAfterSixCalendarMonths() {
        #expect(FreshnessPolicy.dueDate(after: day(2027, 1, 15), calendar: utc) == day(2027, 7, 15))
        #expect(!FreshnessPolicy.isDue(anchor: day(2027, 1, 15), now: day(2027, 7, 14), calendar: utc))
        #expect(FreshnessPolicy.isDue(anchor: day(2027, 1, 15), now: day(2027, 7, 15), calendar: utc))
    }
}

@Suite struct SecondLanguageTests {
    let glossary = try! GlossaryStore.bundled()

    @Test func suggestsTheUsualLanguageOfADestination() {
        #expect(SecondLanguage.suggested(forRegion: "JP") == "ja")
        #expect(SecondLanguage.suggested(forRegion: "en_BR") == "pt-BR")
        #expect(SecondLanguage.suggested(forRegion: "US") == nil)
    }

    @Test func neverOffersTheOwnersOwnLanguage() {
        let english = SecondLanguage.options(home: "en-GB", glossary: glossary, reviewedOnly: false)
        #expect(!english.contains("en") && english.contains("ja") && english.count == glossary.languages.count - 1)
        let german = SecondLanguage.options(home: "de-DE", glossary: glossary, reviewedOnly: false)
        #expect(!german.contains("de") && german.contains("en"))
    }

    @Test func releaseBuildsOfferOnlyReviewedLanguages() {
        #expect(SecondLanguage.options(home: "en", glossary: glossary, reviewedOnly: true).isEmpty,
                "nothing is translator-reviewed yet")
    }
}

@Suite struct SpokenCardTests {
    let glossary = try! GlossaryStore.bundled()

    @Test func readsAllergiesBloodAndContactInTheRequestedLanguage() {
        let input = CardInput(homeLanguage: "en", destinationLanguage: "ja", bloodType: "O-",
                              allergyIDs: ["penicillin"], contactName: "Sam", contactPhone: "+44 7700 900123")
        let lines = SpokenCard.lines(for: input, language: "ja", glossary: glossary).map(\.text)
        #expect(lines.count == 3)
        #expect(lines[0].hasPrefix("重度のアレルギーがあります"))
        #expect(lines[1].contains("O \u{2212}"))
        #expect(lines[2].contains("+ 4 4 7 7 0 0 9 0 0 1 2 3"))
    }

    @Test func picksARealSystemVoiceLanguage() {
        #expect(SpokenCard.voiceLanguage(for: "zh-Hant") == "zh-TW")
        #expect(SpokenCard.voiceLanguage(for: "zh-Hans") == "zh-CN")
        #expect(SpokenCard.voiceLanguage(for: "no") == "nb-NO")
        #expect(SpokenCard.voiceLanguage(for: "en-GB") == "en-GB")
        #expect(SpokenCard.voiceLanguage(for: "ja") == "ja-JP")
    }

    @Test func saysNothingForAnEmptyCard() {
        #expect(SpokenCard.lines(for: CardInput(homeLanguage: "en"), language: "en", glossary: glossary).isEmpty)
    }

    @Test func readsMedicinesAndNotesWithTheRightVoice() {
        let input = CardInput(homeLanguage: "en", destinationLanguage: "ja",
                              medications: [.init(name: "Lantus", inn: "Insulin glargine")], notes: "I am deaf.")
        let lines = SpokenCard.lines(for: input, language: "ja", glossary: glossary)
        #expect(lines.contains { $0.text.contains("Insulin glargine (Lantus)") && $0.language == "ja" })
        #expect(lines.contains { $0.text == "I am deaf." && $0.language == "en" })
        let home = SpokenCard.lines(for: input, language: "en", glossary: glossary)
        #expect(home.allSatisfy { $0.language == "en" })
        #expect(home.last?.text.hasSuffix("I am deaf.") == true)
    }
}

@Suite struct NotesTests {
    let glossary = try! GlossaryStore.bundled()

    func input(_ translation: String?, language: String? = "ja") -> CardInput {
        CardInput(homeLanguage: "en", destinationLanguage: "ja", notes: "Carries an adrenaline pen.",
                  confirmedNoteTranslation: translation, confirmedNoteTranslationLanguage: language)
    }

    @Test func confirmedTranslationIsShownAndLabelled() {
        let c = CardContentBuilder.make(input("アドレナリン自己注射を携帯しています。"), glossary: glossary, directory: nil)
        #expect(c.notes?.primary == "アドレナリン自己注射を携帯しています。")
        #expect(c.notes?.secondary == "Carries an adrenaline pen.")
        #expect(c.notesTranslationMarker == "Machine translation")
        #expect(c.presentBlocks == [.notes])
    }

    @Test func translationForAnotherLanguageIsIgnored() {
        let c = CardContentBuilder.make(input("Übersetzung", language: "de"), glossary: glossary, directory: nil)
        #expect(c.notes?.primary == "Carries an adrenaline pen." && c.notes?.isDraft == true)
        #expect(c.notesTranslationMarker == nil)
    }

    @Test func notesAreTheFirstThingDroppedAndGoOnTheQR() {
        #expect(CardLayoutPlanner.defaultDropOrder.first == .notes)
        let snap = TriageSnapshot(profileID: UUID(), title: "Me", bloodType: "O+", allergies: ["Latex"], conditions: [],
                                  medications: [], contactName: nil, contactPhone: nil, destinationRegion: nil,
                                  isOrganDonor: false, hasDirective: false, updatedAt: .now, notes: "Deaf in left ear")
        #expect(QRPayloadBuilder.build(from: snap).text.contains("NOTES: Deaf in left ear"))
        #expect(QRPayloadBuilder.build(from: snap, byteBudget: 60).droppedFields.first == "notes")
    }
}
