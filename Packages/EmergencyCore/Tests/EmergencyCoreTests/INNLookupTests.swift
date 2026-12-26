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

    @Test(arguments: ["Micardis H", "Micardis 80 H", "Panadol X", "Advil G", "Panadol ➕", "Panadol ⊕",
                      "Panadol ⁺", "Tylenol 300/30 ml", "Advil 200/30 h", "Tylenol ½", "Tylenol #30 #3"])
    func loneLettersAndJoiningSignsNeverGetAGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == nil, "\(typed)")
    }

    @Test(arguments: ["Ventolin 100 mcg/dose", "Ventolin HFA 90 mcg", "Eltroxin 50 micrograms", "Lipitor 20 mg/day",
                      "Lipitor 20mg Tablets 28", "Lipitor 20 mg 30 film-coated tablets", "Lipitor 20 mg × 30",
                      "Lipitor 20 mg *30", "Lipitor 20 mg #30", "Lipitor 20 mg, Qty 30", "Panadol ٥٠٠ mg",
                      "Crocin ५०० mg", "Ｔｙｌｅｎｏｌ 500", "Concor 2.5", "Xanax 0.5", "Glucophage 1,000",
                      "Glucophage 1 000 mg"])
    func ordinaryLabelWritingKeepsTheGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == entry.displayName, "\(typed)")
    }

    @Test(arguments: ["Tylenol with Codeine #3", "Tylenol with Codeine No. 3", "Tylenol with Codeine 3",
                      "Symbicort 160/4.5 mcg/dose", "Seretide 25/250 mcg/actuation", "Augmentin 875/125 mg",
                      "Augmentin 400/57 mg/5 ml", "Percocet 5/325 mg", "Humulin R U-100"])
    func combinationAndInsulinNotationKeepsTheGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == entry.displayName, "\(typed)")
    }

    @Test(arguments: ["Benadryl", "Benadryl 8 mg capsules", "Benadryl Once Daily 10mg Tablets", "Flomax 0.4 mg",
                      "Bena"])
    func aNameThatMeansOtherMedicinesAbroadGetsNoGenericName(typed: String) throws {
        let entry = try #require(index.suggestions(for: typed).first)
        #expect(entry.variesByMarket)
        #expect(index.resolve(entry, for: typed).inn == nil, "\(typed)")
    }

    @Test(arguments: ["PM", "+ codeine", "EXTRA", "Cold & Flu", "with Caffeine", "Night", "-D"])
    func wordsElsewhereOnTheBoxCount(other: String) throws {
        let entry = try #require(index.lookup("Panadol"))
        #expect(index.resolve(entry, for: "Panadol 500 mg", alsoSeen: ["Panadol", other]).inn == nil, "\(other)")
    }

    @Test(arguments: ["Extra Strength", "Take 1 tablet at night", "Keep in a cold place", "Comprimés D'origine",
                      "Do not take extra doses", "500 mg"])
    func ordinaryBoxTextKeepsTheGenericName(other: String) throws {
        let entry = try #require(index.lookup("Panadol"))
        #expect(index.resolve(entry, for: "Panadol 500 mg", alsoSeen: [other]).inn != nil, "\(other)")
    }

    @Test(arguments: [("Mucinex", "DM"), ("Mucinex", "dextromethorphan HBr 30 mg"), ("Advil", "with Acetaminophen"),
                      ("Advil", "DUAL ACTION"), ("Advil", "chlorpheniramine maleate 4 mg"), ("Advil", "phenylephrine HCl 10 mg"),
                      ("Micardis", "telmisartan/amlodipino"), ("Micardis", "hydrochlorothiazide"),
                      ("Buscopan", "Compositum"), ("Aspirin", "Complex"), ("Panadol", "Koffein"),
                      ("Dulcolax", "Stool Softener")])
    func aBoxNamingASecondMedicineGetsNoGenericName(brand: String, line: String) throws {
        let entry = try #require(index.lookup(brand))
        #expect(index.resolve(entry, for: brand, alsoSeen: [brand, line]).inn == nil, "\(brand) + \(line)")
    }

    @Test(arguments: [("Advil", "Ibuprofen Tablets USP, 200 mg"), ("Panadol", "Paracetamol 500 mg"),
                      ("Tylenol", "Acetaminophen 500 mg"), ("Lantus", "insulin glargine injection 100 units/ml"),
                      ("Lipitor", "atorvastatin calcium"), ("Ventolin", "salbutamol sulfate")])
    func aBoxNamingItsOwnIngredientKeepsTheGenericName(brand: String, line: String) throws {
        let entry = try #require(index.lookup(brand))
        #expect(index.resolve(entry, for: brand, alsoSeen: [brand, line]).inn == entry.displayName, "\(brand) + \(line)")
    }

    @Test(arguments: ["Dulcolax softgels", "Dulcolax liqui-gels 100 mg", "Micardis 80 mg 12.5 H"])
    func aDifferentFormulationGetsNoGenericName(typed: String) throws {
        let entry = try #require(index.lookup(typed))
        #expect(index.resolve(entry, for: typed).inn == nil, "\(typed)")
    }

    /// Shown to the reviewing pharmacist: Tools/make_review_pack.py reads this list, so it can't drift.
    @Test(arguments: [
        // review-pack examples: (typed or on the box, other text on the box, generic name added)
        ("Tylenol 500 mg", "", "Paracetamol (Acetaminophen)"),
        ("Tylenol 3", "", ""),
        ("Tylenol PM", "", ""),
        ("Tylenol with Codeine #3", "", "Paracetamol + Codeine"),
        ("Tylenol 300/30", "", ""),
        ("Panadol Extra", "", ""),
        ("Nurofen Plus", "", ""),
        ("Micardis H", "", ""),
        ("Augmentin 875/125 mg", "", "Amoxicillin + Clavulanic acid"),
        ("Humulin R U-100", "", "Insulin human (Human insulin)"),
        ("Lipitor 20 mg 30 film-coated tablets", "", "Atorvastatin"),
        ("Concor 2.5", "", "Bisoprolol"),
        ("Benadryl", "", ""),
        ("Flomax 0.4 mg", "", ""),
        ("Dulcolax softgels", "", ""),
        ("Advil", "with Acetaminophen", ""),
        ("Mucinex", "DM", ""),
        ("Panadol", "Take 1 tablet at night", "Paracetamol (Acetaminophen)"),
        // end of review-pack examples
    ])
    func reviewPackExamples(text: String, box: String, generic: String) throws {
        let entry = try #require(index.lookup(text) ?? index.suggestions(for: text).first)
        let pick = box.isEmpty ? index.resolve(entry, for: text) : index.resolve(entry, for: text, alsoSeen: [box])
        #expect((pick.inn ?? "") == generic, "\(text)")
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
