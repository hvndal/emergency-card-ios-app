import Testing
import Foundation
import SwiftData
import EmergencyCore
@testable import EmergencyCard

@MainActor
@Suite struct ProfileTests {
    @Test func newProfileDefaultsAreSingleLanguageObsidian() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let p = Profile(displayName: "Me — Tokyo Trip")
        container.mainContext.insert(p)
        #expect(p.theme == .oledObsidian)
        #expect(!p.isDualLanguage)
        #expect(p.medications.isEmpty)
    }

    @Test func themeRoundTripsThroughRawValue() {
        let p = Profile(displayName: "Mom — India")
        p.theme = .paramedicHighContrast
        #expect(p.themeRaw == "paramedicHighContrast")
        p.themeRaw = "garbage"
        #expect(p.theme == .oledObsidian)
    }

    @Test func freshnessAnchorPrefersConfirmation() {
        let p = Profile(displayName: "Dad — Daily")
        #expect(p.freshnessAnchor == p.lastEditedAt)
        let confirmed = Date(timeIntervalSinceNow: 60)
        p.lastConfirmedAccurateAt = confirmed
        #expect(p.freshnessAnchor == confirmed)
    }

    @Test func deletingProfileCascadesToMedications() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let ctx = container.mainContext
        let p = Profile(displayName: "Me")
        let m = MedicationItem(name: "Lipitor 20mg", confirmedINN: "Atorvastatin")
        p.medications.append(m)
        ctx.insert(p)
        try ctx.save()
        #expect(try ctx.fetchCount(FetchDescriptor<MedicationItem>()) == 1)
        ctx.delete(p)
        try ctx.save()
        #expect(try ctx.fetchCount(FetchDescriptor<MedicationItem>()) == 0)
    }
}
