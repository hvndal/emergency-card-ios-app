#if DEBUG
import Foundation
import SwiftData

/// A fictional traveller for screenshots and previews. Never present in release builds.
enum DemoData {
    static var isRequested: Bool { ProcessInfo.processInfo.arguments.contains("--demo-data") }

    @MainActor
    static func seed(_ context: ModelContext) {
        let profile = Profile(displayName: "Alex", theme: .paperWhite)
        profile.bloodType = "O+"
        profile.allergyIDs = ["penicillin", "peanuts"]
        profile.conditionIDs = ["type1_diabetes"]
        profile.contactName = "Sam"
        profile.contactPhone = "+44 7700 900123"
        profile.destinationRegion = "JP"
        profile.isOrganDonor = true
        if ProcessInfo.processInfo.arguments.contains("--demo-second-language") {
            profile.destinationLanguage = "ja"
        }
        context.insert(profile)
        let medicine = MedicationItem(name: "Lantus", confirmedINN: "Insulin glargine")
        medicine.profile = profile
        context.insert(medicine)
    }
}
#endif
