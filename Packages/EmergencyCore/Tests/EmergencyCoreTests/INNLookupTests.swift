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

    @Test func noDuplicateBrandKeys() throws {
        let set = try JSONDecoder().decode(INNDataset.self, from: CoreResources.data(named: "inn_drugs"))
        let keys = set.entries.map { INNIndex.normalize($0.brand) }
        #expect(Set(keys).count == keys.count)
    }

    @Test func datasetIsMarkedUnreviewedUntilSignedOff() {
        #expect(index.reviewStatus == "unreviewed")
    }
}
