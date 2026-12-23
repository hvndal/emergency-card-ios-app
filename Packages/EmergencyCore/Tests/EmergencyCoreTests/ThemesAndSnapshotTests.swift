import Testing
import Foundation
@testable import EmergencyCore

@Suite struct ThemesAndSnapshotTests {
    @Test func contrastMathKnownValues() {
        #expect(abs(ContrastMath.ratio(0x000000, 0xFFFFFF) - 21.0) < 0.01)
        #expect(abs(ContrastMath.ratio(0xFFFFFF, 0xFFFFFF) - 1.0) < 0.001)
    }

    @Test(arguments: CardThemeID.allCases)
    func everyThemeMeetsReadabilityTargets(theme: CardThemeID) {
        let p = theme.palette
        #expect(ContrastMath.ratio(p.ink, p.background) >= 7.0, "ink on background (AAA)")
        #expect(ContrastMath.ratio(p.inkSecondary, p.background) >= 4.5, "secondary on background (AA)")
        #expect(ContrastMath.ratio(p.alert, p.background) >= 4.5, "alert on background (AA)")
        #expect(ContrastMath.ratio(p.accent, p.background) >= 3.0, "accent on background (large/UI AA)")
    }

    @Test func whiteAndBlackThemesArePure() {
        #expect(CardThemeID.paperWhite.palette.background == 0xFFFFFF)
        #expect(CardThemeID.oledObsidian.palette.background == 0x000000)
        #expect(CardThemeID.allCases.count == 4)
    }

    @Test func onlyWhiteAndHighContrastAreLight() {
        #expect(CardThemeID.allCases.filter(\.isLight) == [.paperWhite, .paramedicHighContrast])
    }

    @Test func snapshotRoundTripsThroughDisk() throws {
        let snap = TriageSnapshot(
            profileID: UUID(), title: "Me — Tokyo Trip", bloodType: "O+",
            allergies: ["Penicillin"], conditions: ["Type 1 diabetes"],
            medications: [.init(name: "Lantus", inn: "Insulin glargine")],
            contactName: "Sam", contactPhone: "+44 7700 900123",
            destinationRegion: "JP", isOrganDonor: true, hasDirective: false,
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("snap-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try SnapshotStore.write(snap, to: url)
        #expect(SnapshotStore.read(from: url) == snap)
    }

    @Test func missingSnapshotReadsAsNil() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nope-\(UUID().uuidString).json")
        #expect(SnapshotStore.read(from: url) == nil)
    }
}
