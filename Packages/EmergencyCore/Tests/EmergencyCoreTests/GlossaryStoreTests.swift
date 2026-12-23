import Testing
import Foundation
@testable import EmergencyCore

@Suite struct GlossaryStoreTests {
    let store = try! GlossaryStore.bundled()

    @Test func regionalOverrideWinsForBritishAndAustralianEnglish() {
        #expect(store.ui("blood_type", language: "en-GB")?.text == "Blood Group")
        #expect(store.ui("blood_type", language: "en-AU")?.text == "Blood Group")
        #expect(store.ui("blood_type", language: "en-US")?.text == "Blood Type")
        #expect(store.ui("blood_type", language: "en-CA")?.text == "Blood Type")
    }

    @Test func scriptAndRegionNormalisation() {
        #expect(store.ui("blood_type", language: "ja")?.text == "血液型")
        #expect(store.ui("blood_type", language: "zh-CN")?.language == "zh-Hans")
        #expect(store.ui("blood_type", language: "zh-TW")?.language == "zh-Hant")
        #expect(store.ui("blood_type", language: "zh-HK")?.language == "zh-Hant")
        #expect(store.ui("blood_type", language: "nb")?.language == "no")
        #expect(store.ui("blood_type", language: "de-AT")?.language == "de")
        #expect(store.ui("blood_type", language: "pt-PT")?.language == "pt-PT")
        #expect(store.ui("blood_type", language: "pt")?.language == "pt-BR")
        #expect(store.ui("blood_type", language: "fr_CA")?.language == "fr")
    }

    @Test func unknownLanguageFallsBackToEnglishAndSaysSo() {
        let t = store.ui("blood_type", language: "xx")
        #expect(t?.language == "en" && t?.isFallback == true)
    }

    @Test func everyAllergyAndConditionIsTranslatedButUnreviewed() {
        for language in store.languages where language != "en" {
            for section in [GlossaryStore.Section.allergy, .condition] {
                for id in store.ids(section) {
                    let term = store.term(section, id: id, language: language)
                    #expect(term?.isFallback == false && term?.isReviewed == false, "\(id) in \(language)")
                }
            }
        }
    }

    /// Two entries with the same name (peanuts vs tree nuts, say) would let someone pick the wrong one.
    @Test func noTwoTermsShareANameInAnyLanguage() {
        for language in store.languages {
            for section in [GlossaryStore.Section.allergy, .condition] {
                let names = store.ids(section).compactMap { store.term(section, id: $0, language: language)?.text.lowercased() }
                #expect(Set(names).count == names.count, "duplicate names in \(language): \(names.filter { n in names.filter { $0 == n }.count > 1 })")
            }
        }
    }

    @Test func nothingIsReportedReviewedUntilATranslatorSignsOff() {
        #expect(store.reviewedLanguages.isEmpty)
        #expect(store.ui("blood_type", language: "ja")?.isReviewed == false)
        #expect(store.ui("blood_type", language: "en")?.isReviewed == false)
    }

    @Test func summaryKeepsAShortListInTheOwnersLanguageAndDropsTypedCopies() throws {
        let french = try #require(store.term(.allergy, id: "penicillin", language: "fr")?.text)
        let lists = store.summary(.allergy, ids: ["penicillin"], typed: [french.uppercased(), "Penicillin", "Kiwi"],
                                  language: "fr")
        #expect(lists.full == ["\(french) (Penicillin)", "Kiwi"])
        #expect(lists.short == [french, "Kiwi"])
        let english = store.summary(.allergy, ids: ["penicillin"], typed: [french, "Kiwi"], language: "en",
                                    aliasLanguages: ["fr"])
        #expect(english.full == english.short && english.full == ["Penicillin", "Kiwi"])
    }

    @Test func missingIDsReturnNil() {
        #expect(store.term(.allergy, id: "not_a_real_allergy", language: "en") == nil)
    }

    @Test func everyUIHeaderResolvesInEveryGlossaryLocale() throws {
        let data = try CoreResources.data(named: "medical_glossary")
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let locales = try #require(json["locales"] as? [String])
        let ui = try #require(json["ui"] as? [String: Any])
        for locale in locales {
            for key in ui.keys {
                let t = store.ui(key, language: locale)
                #expect(t != nil && t?.isFallback == false, "\(key) in \(locale)")
            }
        }
    }

    @Test func rtlComesFromTheDataset() {
        #expect(store.rtlLanguages == ["ar", "he"])
        #expect(store.isRTL("ar-EG") && !store.isRTL("ja"))
    }
}
