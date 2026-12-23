import Testing
import Foundation
@testable import EmergencyCore

@Suite struct EmergencyNumbersTests {
    let directory: EmergencyNumberDirectory

    init() throws { directory = try EmergencyNumberDirectory.bundled() }

    @Test func coversAtLeast100Countries() {
        #expect(directory.count >= 100)
    }

    @Test func japanGroupsAmbulanceAndPoliceSeparately() {
        let groups = directory.headerGroups(forRegion: "JP")
        #expect(groups.map(\.number) == ["119", "110"])
        #expect(groups.first?.services == [.ambulance])
        #expect(directory.headerGroups(forRegion: "JP", includeFire: true).first?.services == [.ambulance, .fire])
    }

    @Test func singleNumberCountriesCollapseToOneGroup() {
        let us = directory.headerGroups(forRegion: "US")
        #expect(us.count == 1)
        #expect(us.first?.number == "911")
        #expect(us.first?.services == [.ambulance, .police])
        #expect(directory.headerGroups(forRegion: "CA").first?.number == "911")
        #expect(directory.headerGroups(forRegion: "ES").first?.number == "112")
    }

    @Test func knownCountrySpotChecks() {
        #expect(directory.numbers(forRegion: "GB")?.ambulance == "999")
        #expect(directory.numbers(forRegion: "GB")?.general == "112")
        #expect(directory.numbers(forRegion: "AU")?.ambulance == "000")
        #expect(directory.numbers(forRegion: "CH")?.ambulance == "144")
        #expect(directory.numbers(forRegion: "KR")?.ambulance == "119")
        #expect(directory.numbers(forRegion: "KR")?.police == "112")
        #expect(directory.numbers(forRegion: "CN")?.ambulance == "120")
        #expect(directory.numbers(forRegion: "CN")?.police == "110")
        #expect(directory.numbers(forRegion: "IN")?.general == "112")
    }

    @Test func regionStringsAreForgiving() {
        #expect(directory.numbers(forRegion: "jp")?.code == "JP")
        #expect(directory.numbers(forRegion: "en_JP")?.code == "JP")
        #expect(directory.numbers(forRegion: "en-AU")?.code == "AU")
        #expect(directory.numbers(forRegion: "UK")?.code == "GB")
    }

    @Test func unknownRegionNeverGuesses() {
        #expect(directory.numbers(forRegion: "ZZ") == nil)
        #expect(directory.headerGroups(forRegion: "ZZ").isEmpty)
        #expect(directory.headerGroups(forRegion: "").isEmpty)
    }

    @Test func everyNumberIsDigitsOnlyAndEveryRowHasOne() throws {
        for c in directory.allCountries {
            let all = [c.ambulance, c.police, c.fire, c.general].compactMap { $0 }
            #expect(!all.isEmpty, "\(c.code) has no numbers")
            for n in all {
                let digitsOnly = n.allSatisfy { $0.isNumber }   // outside #expect: the macro mis-reads `rethrows`
                #expect(digitsOnly, "\(c.code): \(n)")
            }
        }
    }

    @Test func datasetIsMarkedUnreviewedUntilVerified() {
        #expect(directory.reviewStatus == "unreviewed")
    }
}
