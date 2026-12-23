import Testing
import Foundation
@testable import EmergencyCore

// MARK: - Safe zone

@Suite struct SafeZoneTests {
    @Test func standardProfileMatchesDesignFrame() {
        let z = SafeZone.make(profile: .standard, clock: .standard, notifications: 2)
        let notif = z.occupied.first { $0.kind == .notifications }!.rect
        #expect(notif.y == 590 && notif.height == 150, "matches the Figma simulator frame")
        let buttons = z.occupied.first { $0.kind == .bottomButtons }!.rect
        #expect(buttons.y == 756)
        #expect(z.content.y == 212 && z.content.maxY == 582)
    }

    @Test func contentNeverOverlapsSystemUI() {
        for profile in LockScreenProfile.all {
            for clock in ClockStyle.allCases {
                for notifications in [0, 1, 2, 4] {
                    let z = SafeZone.make(profile: profile, clock: clock, notifications: notifications, widgetRow: false)
                    let label = "\(profile.id) \(clock) n=\(notifications)"
                    #expect(z.content.height > 0, "\(label)")
                    #expect(z.overlaps(z.content).isEmpty, "\(label)")
                    #expect(z.content.x >= 0 && z.content.maxX <= profile.width, "\(label)")
                }
            }
        }
    }

    @Test func compactClockAndFewerNotificationsGiveMoreRoom() {
        let std = SafeZone.make(profile: .standard, clock: .standard, notifications: 2).content.height
        let compact = SafeZone.make(profile: .standard, clock: .compact, notifications: 2).content.height
        let none = SafeZone.make(profile: .standard, clock: .standard, notifications: 0).content.height
        let many = SafeZone.make(profile: .standard, clock: .standard, notifications: 4).content.height
        #expect(compact > std && none > std && many < std)
    }

    @Test func widgetRowTakesSpace() {
        let without = SafeZone.make(profile: .standard, widgetRow: false).content.height
        let with = SafeZone.make(profile: .standard, widgetRow: true).content.height
        #expect(abs((without - with) - SafeZone.widgetRowHeight) < 0.001)
    }

    @Test func notificationCountIsClamped() {
        let z = SafeZone.make(profile: .standard, notifications: 99)
        #expect(z.notificationCount == 6)
        let neg = SafeZone.make(profile: .standard, notifications: -3)
        #expect(neg.notificationCount == 0)
    }

    @Test func pixelSizesAreNativeResolution() {
        #expect(LockScreenProfile.standard.pixelWidth == 1206 && LockScreenProfile.standard.pixelHeight == 2622)
        #expect(LockScreenProfile.pro.pixelWidth == 1320 && LockScreenProfile.pro.pixelHeight == 2868)
    }

    @Test func nearestProfileOfAnExactAspectIsItself() {
        for p in LockScreenProfile.all {
            #expect(abs(LockScreenProfile.nearest(toAspect: p.aspectRatio).aspectRatio - p.aspectRatio) < 1e-9)
        }
    }
}

// MARK: - Layout planner

@Suite struct CardLayoutPlannerTests {
    /// The Japan sample from the design: 646pt of content.
    static func sample() -> [CardBlock] {
        [(CardBlockID.numbers, 56.0), (.allergies, 150), (.bloodType, 110), (.conditions, 90),
         (.medications, 60), (.contact, 60), (.donor, 24)]
            .map { CardBlock(id: $0.0, height: $0.1, tier: CardBlock.defaultTier(for: $0.0)) }
    }

    @Test func withoutShrinkingTheLeftoverIsReportedAsOverflow() {
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: 100, minimumScale: 1)
        #expect(plan.scale == 1 && plan.overflows)
    }

    @Test func everythingFitsWhenThereIsRoom() {
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: 700)
        #expect(plan.dropped.isEmpty && plan.scale == 1 && !plan.overflows)
        #expect(plan.kept.count == 7)
    }

    @Test func standardClockDropsAllOptionalAndImportantBlocksInOrder() {
        let z = SafeZone.make(profile: .standard, clock: .standard, notifications: 2)
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: z.content.height)
        #expect(plan.dropped == [.donor, .medications, .conditions, .contact])
        #expect(plan.kept.map(\.id) == [.numbers, .allergies, .bloodType])
        #expect(!plan.overflows)
    }

    @Test func compactClockKeepsTheContact() {
        let z = SafeZone.make(profile: .standard, clock: .compact, notifications: 2)
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: z.content.height)
        #expect(plan.dropped == [.donor, .medications, .conditions])
        #expect(plan.kept.contains { $0.id == .contact })
    }

    @Test func criticalBlocksAreNeverDropped() {
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: 100)
        let ids = Set(plan.kept.map(\.id))
        #expect(ids.isSuperset(of: [.numbers, .allergies, .bloodType]))
        #expect(plan.scale == CardLayoutPlanner.minimumScale)
        #expect(plan.overflows, "must tell the UI to warn instead of silently clipping")
    }

    @Test func shrinksCriticalBlocksBeforeGivingUp() {
        // 348pt of critical content in 300pt: scale ~0.86, still above the floor, so it fits.
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: 300)
        #expect(plan.scale < 1 && plan.scale >= CardLayoutPlanner.minimumScale)
        #expect(!plan.overflows)
        #expect(plan.usedHeight <= 300.5)
    }

    @Test func orderOfKeptBlocksIsPreserved() {
        let plan = CardLayoutPlanner.plan(blocks: Self.sample(), available: 450)
        let original = Self.sample().map(\.id)
        let indices = plan.kept.compactMap { original.firstIndex(of: $0.id) }
        #expect(indices == indices.sorted())
    }
}

// MARK: - Script, direction and dual-script plan

@Suite struct ScriptSupportTests {
    static let scriptCases: [(String, ScriptFamily)] = [
        ("ja", .cjkJapanese), ("ko", .cjkKorean), ("zh-Hans", .cjkSimplified), ("zh-CN", .cjkSimplified),
        ("zh-Hant", .cjkTraditional), ("zh-TW", .cjkTraditional), ("zh-HK", .cjkTraditional),
        ("ar", .arabic), ("ar-EG", .arabic), ("he", .hebrew), ("hi", .devanagari), ("th", .thai),
        ("ru", .cyrillic), ("el", .greek), ("en", .latin), ("en_GB", .latin), ("es-MX", .latin), ("xx", .latin),
    ]

    @Test(arguments: ScriptSupportTests.scriptCases)
    func scriptResolution(code: String, expected: ScriptFamily) {
        #expect(ScriptFamily.resolve(code) == expected)
    }

    @Test func trackingIsDisabledForJoinedScripts() {
        for s in [ScriptFamily.arabic, .devanagari, .bengali, .thai] { #expect(!s.allowsTracking) }
        #expect(ScriptFamily.latin.allowsTracking)
        #expect(ScriptFamily.arabic.lineHeightMultiplier >= 1.5)
    }

    @Test func rtlCoversTheGlossaryList() throws {
        let data = try CoreResources.data(named: "medical_glossary")
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let glossaryRTL = try #require(json["rtl"] as? [String])
        #expect(Set(glossaryRTL).isSubset(of: LanguageDirection.rtlLanguages))
        #expect(LanguageDirection.direction(of: "ar-SA") == .rightToLeft)
        #expect(LanguageDirection.direction(of: "he") == .rightToLeft)
        #expect(LanguageDirection.direction(of: "ja") == .leftToRight)
    }

    @Test func bidiIsolatesWrapWithoutChangingContent() {
        let phone = BidiText.isolateLTR("+44 7700 900123")
        #expect(phone.hasPrefix("\u{2066}") && phone.hasSuffix("\u{2069}"))
        #expect(phone.dropFirst().dropLast() == "+44 7700 900123")
    }

    @Test func dualOnlyWhenTheBaseLanguagesDiffer() {
        let single = DualScriptPlan(destination: "en-GB", home: "en-US")
        #expect(!single.isDual && single.secondaryLanguage == nil)
        let dual = DualScriptPlan(destination: "ja", home: "en-GB")
        #expect(dual.isDual)
        #expect(dual.primaryScript == .cjkJapanese && dual.secondaryScript == .latin)
        #expect(!dual.mixedDirection)
    }

    @Test func arabicDestinationWithEnglishHomeIsMixedDirection() {
        let plan = DualScriptPlan(destination: "ar", home: "en")
        #expect(plan.primaryDirection == .rightToLeft && plan.secondaryDirection == .leftToRight)
        #expect(plan.mixedDirection)
    }
}

// MARK: - Export specs and QR payload

@Suite struct ExportSpecTests {
    @Test func cr80Dimensions() {
        #expect(abs(CR80.widthPoints - 242.65) < 0.05)
        #expect(abs(CR80.heightPoints - 153.01) < 0.05)
        #expect(CR80.pixels(fromMM: CR80.widthMM, dpi: 300) == 1011)
        #expect(CR80.pixels(fromMM: CR80.heightMM, dpi: 300) == 638)
        let sheet = CR80.foldSheetPoints(marginMM: 10)
        #expect(sheet.height > 2 * CR80.heightPoints && sheet.width > CR80.widthPoints)
    }

    static func snapshot(allergies: [String] = ["Penicillin", "Peanuts"],
                         conditions: [String] = ["Type 1 diabetes"],
                         meds: [TriageSnapshot.Medication] = [.init(name: "Lantus", inn: "Insulin glargine")],
                         donor: Bool = true) -> TriageSnapshot {
        TriageSnapshot(profileID: UUID(), title: "Me", bloodType: "O+", allergies: allergies, conditions: conditions,
                       medications: meds, contactName: "Sam", contactPhone: "+44 7700 900123",
                       destinationRegion: "JP", isOrganDonor: donor, hasDirective: false, updatedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func payloadIsPlainTextAndComplete() {
        let r = QRPayloadBuilder.build(from: Self.snapshot())
        #expect(r.text.hasPrefix("EMERGENCY MEDICAL INFO\nBLOOD: O+\nALLERGIES: Penicillin; Peanuts"))
        #expect(r.text.contains("MEDS: Insulin glargine (Lantus)"))
        #expect(r.text.contains("CONTACT: +44 7700 900123 (Sam)"))
        #expect(r.text.contains("ORGAN DONOR: YES"))
        #expect(r.droppedFields.isEmpty && !r.overBudget && r.byteCount <= QRPayloadBuilder.defaultByteBudget)
    }

    @Test func overBudgetDropsLowPriorityFieldsFirstAndKeepsAllergiesAndBlood() {
        let many = (1...12).map { "Condition number \($0) with a long descriptive name" }
        let r = QRPayloadBuilder.build(from: Self.snapshot(conditions: many), byteBudget: 200)
        #expect(r.droppedFields.first == "donor")
        #expect(r.text.contains("BLOOD: O+") && r.text.contains("ALLERGIES: Penicillin; Peanuts"))
        #expect(!r.text.contains("CONDITIONS:"))
    }

    @Test func neverTruncatesAllergiesEvenWhenOverBudget() {
        let allergies = (1...30).map { "Allergen\($0)" }
        let r = QRPayloadBuilder.build(from: Self.snapshot(allergies: allergies), byteBudget: 120)
        #expect(r.overBudget, "must flag it for the UI instead of cutting an allergy")
        #expect(allergies.allSatisfy { r.text.contains($0) })
    }

    @Test func controlCharactersGoAndLineBreaksNeverJoinWords() {
        let r = QRPayloadBuilder.build(from: Self.snapshot(allergies: ["Peni\u{0007}cillin\u{202E}"]))
        #expect(r.text.contains("ALLERGIES: Penicillin"))
        #expect(r.text.split(separator: "\n").count == 7)
        #expect(QRPayloadBuilder.clean("Warfarin 5\r\n10 mg\tFridays") == "Warfarin 5; 10 mg; Fridays")
        #expect(QRPayloadBuilder.clean("\u{0645}\u{06CC}\u{200C}\u{0634}\u{0648}\u{062F}").contains("\u{200C}"))
    }

    @Test func longEntriesAreNeverCutWhileTheyFit() {
        let long = "Severe reaction to every medicine in the fluoroquinolone family, including ciprofloxacin and levofloxacin"
        let r = QRPayloadBuilder.build(from: Self.snapshot(allergies: [long]))
        #expect(r.text.contains(long) && r.truncatedFields.isEmpty && r.droppedFields.isEmpty)
    }

    @Test func onlyNotesAreShortenedAndItIsReported() {
        let note = String(repeating: "Please call my daughter before any surgery. ", count: 12)
        var snap = Self.snapshot()
        snap = TriageSnapshot(profileID: snap.profileID, title: "Me", bloodType: "O+", allergies: ["Latex"],
                              conditions: [], medications: [], contactName: "\u{05D3}\u{05D5}\u{05D3}",
                              contactPhone: "+972 50 123 4567", destinationRegion: nil, isOrganDonor: false,
                              hasDirective: false, updatedAt: snap.updatedAt, notes: note)
        let r = QRPayloadBuilder.build(from: snap, byteBudget: 220)
        #expect(r.truncatedFields == ["notes"] && r.droppedFields.isEmpty && !r.overBudget && r.byteCount <= 220)
        #expect(r.text.contains("NOTES: Please call my daughter") && r.text.hasSuffix("…"))
        // The number stays ahead of a right-to-left name, so its digit groups can't flip.
        #expect(r.text.contains("CONTACT: +972 50 123 4567 (\u{05D3}\u{05D5}\u{05D3})"))
        #expect(QRPayloadBuilder.missing([.notes, .contact, .allergies], from: r) == [.notes])
    }

    @Test(arguments: [150, 158, 167, 175, 184, 192, 201, 209, 218, 226])
    func shortenedNotesNeverEndInsideAWordOrAFigure(budget: Int) throws {
        let snap = TriageSnapshot(profileID: UUID(), title: "Me", bloodType: nil, allergies: [], conditions: [],
                                  medications: [], contactName: nil, contactPhone: nil, destinationRegion: nil,
                                  isOrganDonor: false, hasDirective: false, updatedAt: .now,
                                  notes: String(repeating: "Take 15 mg of x. ", count: 20))
        let r = QRPayloadBuilder.build(from: snap, byteBudget: budget)
        let kept = try #require(r.text.split(separator: "\n").last).dropFirst("NOTES: ".count).dropLast()
        #expect(r.truncatedFields == ["notes"] && r.byteCount <= budget)
        #expect(["Take", "mg", "of", "x."].contains(String(kept.split(separator: " ").last ?? "")), "\(kept)")
    }

    @Test func excerptsOfTextWithoutSpacesKeepFiguresWithTheirUnits() {
        let note = "毎日15mgを服用しています。"
        for limit in 0...note.utf8.count {
            let kept = QRPayloadBuilder.excerpt(of: note, maxBytes: limit)
            #expect(note.hasPrefix(kept) && kept.utf8.count <= limit)
            #expect(kept.last?.isNumber != true && !kept.hasSuffix("m"), "\(limit): \(kept)")
        }
        #expect(QRPayloadBuilder.excerpt(of: "Insulin 10 mg daily", maxBytes: 12) == "Insulin")
        #expect(QRPayloadBuilder.excerpt(of: "Insulin 10 mg daily", maxBytes: 13) == "Insulin 10 mg")
        #expect(QRPayloadBuilder.excerpt(of: "Deaf. Lip-reads well", maxBytes: 7) == "Deaf.")
    }

    @Test(arguments: [("Give 5-10 mg", "Give"), ("Give 5 - 10 mg", "Give"), ("Give 5 to 10 mg", "Give"),
                      ("Take 1/2 tablet", "Take"), ("Dose at 8:30 pm", "Dose at"), ("BP 120/80 mmHg", "BP"),
                      ("INR target 2.0-3.0 daily", "INR target"), ("Take 2 x 500 mg", "Take")])
    func excerptsNeverEndOnHalfARangeRatioOrTime(note: String, safe: String) {
        for limit in 0..<note.utf8.count {
            let kept = QRPayloadBuilder.excerpt(of: note, maxBytes: limit)
            // Either nothing that could mislead, or the note cut after a whole dose.
            #expect(safe.hasPrefix(kept) || kept.hasSuffix("mg") || kept.hasSuffix("tablet") || kept.hasSuffix("pm"),
                    "\(limit): \(kept)")
        }
    }

    @Test(arguments: ["每天服用15毫克华法林", "毎日15ミリグラム", "خذ ٢٫٥ ملغ", "服用１．５毫克"])
    func excerptsInOtherScriptsNeverSplitADose(note: String) {
        for limit in 0..<note.utf8.count {
            let kept = QRPayloadBuilder.excerpt(of: note, maxBytes: limit)
            #expect(kept.last?.isNumber != true && !["毫", "ミリ", "．", "٫"].contains { kept.hasSuffix($0) },
                    "\(limit): \(kept)")
        }
    }

    @Test func aShortenedNoteKeepsOnlyWholeSentences() {
        let note = "Rheumatoid arthritis. I take methotrexate 10 mg once a week, never daily. Folic acid on Fridays."
        #expect(QRPayloadBuilder.wholeSentences(of: note, in: "Rheumatoid arthritis. I take methotrexate 10 mg")
                == "Rheumatoid arthritis.")
        #expect(QRPayloadBuilder.wholeSentences(of: note, in: "Rheumatoid arthritis") == "")
        let dose = "Keep cool. Take 2.5 mg daily"
        #expect(QRPayloadBuilder.wholeSentences(of: dose, in: "Keep cool. Take 2.") == "Keep cool.")
    }

    /// Guard: the QR can only ever carry what `TriageSnapshot` holds. If someone adds an address,
    /// passport or insurance field to the snapshot, this fails and forces a deliberate review.
    @Test func snapshotFieldAllowlistIsExactlyTheSafeTriageSet() {
        let labels = Set(Mirror(reflecting: Self.snapshot()).children.compactMap { $0.label })
        // shortAllergies and shortConditions are the same two lists without the English beside each term.
        let allowed: Set<String> = ["profileID", "title", "bloodType", "allergies", "conditions", "medications",
                                    "contactName", "contactPhone", "destinationRegion", "isOrganDonor",
                                    "hasDirective", "updatedAt", "notes", "shortAllergies", "shortConditions"]
        #expect(labels == allowed)
        for forbidden in ["passport", "address", "insurance", "dateOfBirth", "email"] {
            #expect(!labels.contains { $0.lowercased().contains(forbidden.lowercased()) })
        }
    }
}
