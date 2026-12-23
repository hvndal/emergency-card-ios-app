import HealthKit

/// Reads one thing from Apple Health, only when the user taps the button: blood type. Never writes,
/// never reads anything else, and nothing leaves the phone.
enum HealthImporter {
    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static func bloodType() async throws -> String? {
        let store = HKHealthStore()
        try await store.requestAuthorization(toShare: [], read: [HKCharacteristicType(.bloodType)])
        switch try store.bloodType().bloodType {
        case .aPositive: return "A+"
        case .aNegative: return "A-"
        case .bPositive: return "B+"
        case .bNegative: return "B-"
        case .abPositive: return "AB+"
        case .abNegative: return "AB-"
        case .oPositive: return "O+"
        case .oNegative: return "O-"
        case .notSet: return nil
        @unknown default: return nil
        }
    }
}
