import Foundation
import SwiftData

@Model
final class MedicationItem {
    @Attribute(.unique) var id: UUID
    /// Exactly what the user typed or scanned, e.g. "Lipitor 20mg".
    var name: String
    var dose: String
    var frequency: String
    /// WHO INN the user confirmed from the offline chip ("Atorvastatin"). nil = not matched / not confirmed.
    var confirmedINN: String?
    var addedViaScan: Bool
    var profile: Profile?

    init(name: String, dose: String = "", frequency: String = "",
         confirmedINN: String? = nil, addedViaScan: Bool = false) {
        self.id = UUID()
        self.name = name
        self.dose = dose
        self.frequency = frequency
        self.confirmedINN = confirmedINN
        self.addedViaScan = addedViaScan
    }
}
