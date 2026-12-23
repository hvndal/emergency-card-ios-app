import Testing
import Foundation
@testable import EmergencyCore

@Suite struct INNLookupTests {
    let index: INNIndex

    init() throws { index = try INNIndex.bundled() }

    @Test func datasetHasAtLeast250Entries() {
        #expect(index.count >= 250)
    }

    @Test(arguments: ["Tylenol", "Panadol", "Crocin"])
    func paracetamolBrands(brand: String) {
        let hit = index.lookup(brand)
        #expect(hit?.inn == "Paracetamol")
        #expect(hit?.alt == "Acetaminophen")
        #expect(hit?.displayName == "Paracetamol (Acetaminophen)")
    }

    @Test func atorvastatinBrandsAndDoseText() {
        #expect(index.lookup("Lipitor")?.inn == "Atorvastatin")
        #expect(index.lookup("Atocor")?.inn == "Atorvastatin")
        #expect(index.lookup("Lipitor 20mg")?.inn == "Atorvastatin")
        #expect(index.lookup("lipitor 20 mg once daily")?.inn == "Atorvastatin")
    }

    @Test func epinephrineAndSalbutamolAlternates() {
        #expect(index.lookup("EpiPen")?.displayName == "Epinephrine (Adrenaline)")
        #expect(index.lookup("Ventolin")?.displayName == "Salbutamol (Albuterol)")
        #expect(index.lookup("Glucophage")?.inn == "Metformin")
    }

    @Test func punctuationAndCaseInsensitive() {
        #expect(index.lookup("toprol xl")?.inn == "Metoprolol")
        #expect(index.lookup("Toprol-XL 50")?.inn == "Metoprolol")
        #expect(index.lookup("z pak")?.inn == "Azithromycin")
        #expect(index.lookup("PLAN B")?.inn == "Levonorgestrel")
    }

    @Test func unknownBrandReturnsNilNeverGuesses() {
        #expect(index.lookup("Zzyzxol 500mg") == nil)
        #expect(index.lookup("") == nil)
        #expect(index.lookup("500 mg") == nil)
    }

    @Test func combinationsAreFlagged() {
        #expect(index.lookup("Augmentin")?.combo == true)
        #expect(index.lookup("Augmentin")?.inn == "Amoxicillin + Clavulanic acid")
        #expect(index.lookup("Tylenol")?.combo == false)
    }

    @Test func travelAndAmbiguityFlags() {
        #expect(index.lookup("Adderall")?.controlled == true)
        #expect(index.lookup("Benadryl")?.ambiguous == true)
        #expect(index.lookup("Lipitor")?.controlled == false)
    }

    @Test func suggestionsWhileTyping() {
        let ven = index.suggestions(for: "ven", limit: 3)
        #expect(ven.contains { $0.brand == "Ventolin" })
        #expect(index.suggestions(for: "Tylenol 500mg").first?.brand == "Tylenol")
        #expect(index.suggestions(for: "v").isEmpty)
        #expect(index.suggestions(for: "ven", limit: 0).isEmpty)
    }

    @Test(arguments: ["Tylenol", "tylenol 500 mg", "Tylenol 500", "Tylenol Extra Strength", "Tylenol 8 hour",
                      "Tylenol 500mg caplets", "Tylenol acetaminophen 500 mg"])
    func doseAndPackWordsKeepTheGenericName(typed: String) throws {
        let entry = try #require(index.lookup("Tylenol"))
        let pick = index.resolve(entry, for: typed)
        #expect(pick.name == typed && pick.inn == entry.displayName)
    }

    @Test(arguments: ["Tylenol 3", "Tylenol #3", "Tylenol PM", "Tylenol Cold", "Advil Cold & Sinus",
                      "Nurofen Plus", "Panadol Extra", "Claritin-D", "Tylenol No. 3"])
    func otherIngredientHintsNeverGetAGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        let pick = index.resolve(entry, for: typed)
        #expect(pick.inn == nil, "\(typed) resolved to \(pick.inn ?? "")")
        #expect(pick.name == typed)
    }

    @Test(arguments: ["Tylenol 300/30", "Tylenol 300 mg/30 mg", "Panadol 500/8", "Tylenol 500+30",
                      "Tylenol 500 mg + 30 mg", "Tylenol #3 x 30", "Tylenol 3 x 30", "Panadol+", "Panadol＋",
                      "Nurofen 200mg/12.8mg", "Nurofen+", "Advil 200/30", "Tylenol 500mg 30mg", "Panadol 500, 65",
                      "Tylenol 325-30", "Tylenol & 30", "Tylenol 500 30"])
    func aSecondStrengthOrAJoinerNeverGetsAGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(!entry.combo)
        let pick = index.resolve(entry, for: typed)
        #expect(pick.inn == nil, "\(typed) resolved to \(pick.inn ?? "")")
    }

    @Test(arguments: ["Tylenol 500 mg x 100", "Tylenol 500mg 100 caplets", "Tylenol 500 mg 1 tablet twice daily",
                      "Tylenol 650 mg 8 hour", "Tylenol 160 mg/5 ml", "Tylenol 160mg/5ml 120 ml",
                      "Advil 200 mg 2 x daily", "Lipitor 20 mg once daily"])
    func oneStrengthWithPackAndScheduleKeepsTheGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == entry.displayName, "\(typed)")
    }

    @Test(arguments: ["Augmentin 875/125", "Augmentin 875+125 mg", "Symbicort 160/4.5", "Advair 250/50",
                      "Percocet 5/325", "Percocet 2.5/325", "Humulin 70/30", "Humalog Mix 75/25"])
    func combinationsAndInsulinMixesKeepTheirStrengths(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == entry.displayName, "\(typed)")
    }

    @Test func aHalfTypedBrandIsCompleted() throws {
        let entry = try #require(index.lookup("Lomotil"))
        let pick = index.resolve(entry, for: "Lom")
        #expect(pick.name == "Lomotil" && pick.inn == entry.displayName)
    }

    @Test func insulinLettersAndRatiosAreUnderstood() throws {
        let humulin = try #require(index.lookup("Humulin"))
        #expect(index.resolve(humulin, for: "Humulin R 100 units/ml").inn != nil)
        #expect(index.resolve(humulin, for: "Humulin 70/30").inn != nil)
        let lantus = try #require(index.lookup("Lantus"))
        #expect(index.resolve(lantus, for: "Lantus SoloStar 100 units/ml").inn != nil)
    }

    @Test func noDuplicateBrandKeys() throws {
        let set = try JSONDecoder().decode(INNDataset.self, from: CoreResources.data(named: "inn_drugs"))
        let keys = set.entries.map { INNIndex.normalize($0.brand) }
        #expect(Set(keys).count == keys.count)
    }

    @Test func datasetIsMarkedUnreviewedUntilSignedOff() {
        #expect(index.reviewStatus == "unreviewed")
    }
}
