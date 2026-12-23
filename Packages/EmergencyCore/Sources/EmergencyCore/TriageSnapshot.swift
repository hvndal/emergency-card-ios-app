import Foundation

/// The small "safe triage" subset that widgets, the Control Center control and the Watch may read
/// while the phone is locked. The full profile stays in the `.complete`-protected SwiftData store.
/// Never put passport numbers, home address or insurance IDs in here.
public struct TriageSnapshot: Codable, Sendable, Equatable {
    public struct Medication: Codable, Sendable, Equatable {
        public let name: String
        public let inn: String?
        public init(name: String, inn: String?) { self.name = name; self.inn = inn }

        /// "Insulin glargine (Lantus)": the generic name first, then the name on the pack.
        public var displayName: String {
            guard let inn, !inn.isEmpty, inn.lowercased() != name.lowercased() else { return name }
            return "\(inn) (\(name))"
        }
    }

    public let profileID: UUID
    public let title: String
    public let bloodType: String?
    public let allergies: [String]
    public let conditions: [String]
    /// The same lists in the owner's language alone, for widgets with no room for the English beside each term.
    /// Nil when they would read the same, and in summaries written before this field existed.
    public let shortAllergies: [String]?
    public let shortConditions: [String]?
    public let medications: [Medication]
    public let contactName: String?
    public let contactPhone: String?
    public let destinationRegion: String?
    public let isOrganDonor: Bool
    public let hasDirective: Bool
    public let updatedAt: Date
    /// Free text the owner wrote for a responder. Shown on lock-screen surfaces, so the editor warns.
    public let notes: String?

    public init(profileID: UUID, title: String, bloodType: String?, allergies: [String], conditions: [String],
                medications: [Medication], contactName: String?, contactPhone: String?,
                destinationRegion: String?, isOrganDonor: Bool, hasDirective: Bool, updatedAt: Date,
                notes: String? = nil, shortAllergies: [String]? = nil, shortConditions: [String]? = nil) {
        self.profileID = profileID; self.title = title; self.bloodType = bloodType
        self.allergies = allergies; self.conditions = conditions; self.medications = medications
        self.contactName = contactName; self.contactPhone = contactPhone
        self.destinationRegion = destinationRegion; self.isOrganDonor = isOrganDonor
        self.hasDirective = hasDirective; self.updatedAt = updatedAt
        self.notes = notes
        self.shortAllergies = shortAllergies; self.shortConditions = shortConditions
    }
}

public enum SnapshotStore {
    public static let appGroupID = "group.com.mander.emergencycard"

    public enum StoreError: Error { case noContainer }

    public static func defaultFileURL(groupID: String = appGroupID) -> URL? {
        #if canImport(Darwin)
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent("triage_snapshot.json")
        #else
        nil     // App Groups only exist on Apple platforms; Linux is used for tests.
        #endif
    }

    /// Readable after first unlock (so lock-screen surfaces work), excluded from device backups
    /// (so health data never lands in an iCloud backup).
    public static func write(_ snapshot: TriageSnapshot, to url: URL) throws {
        let data = try encode(snapshot)
        #if os(iOS) || os(watchOS)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
        try data.write(to: url, options: [.atomic])
        #endif
        var target = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try target.setResourceValues(values)
    }

    public static func read(from url: URL) -> TriageSnapshot? {
        (try? Data(contentsOf: url)).flatMap(decode)
    }

    /// Same encoding on disk and on the wire to the Watch.
    public static func encode(_ snapshot: TriageSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(snapshot)
    }

    public static func decode(_ data: Data) -> TriageSnapshot? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(TriageSnapshot.self, from: data)
    }
}
