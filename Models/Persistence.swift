import Foundation
import SwiftData

/// Local-only storage. No CloudKit, no iCloud, no backup.
///  - Store directory is `.complete` protected: unreadable while the phone is locked.
///    Lock-screen surfaces (widgets, Control, Watch) read `TriageSnapshot` instead.
///  - Excluded from device backups, so health data never lands in an iCloud backup.
///    Trade-off: a restored or new phone starts empty. Settings says so; moving cards over is not built yet.
enum Persistence {

    static func storeDirectory() throws -> URL {
        let fm = FileManager.default
        let base = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                              appropriateFor: nil, create: true)
        var dir = base.appendingPathComponent("Store", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true,
                               attributes: [.protectionKey: FileProtectionType.complete])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try dir.setResourceValues(values)
        return dir
    }

    @MainActor
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Profile.self, MedicationItem.self])
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        } else {
            let url = try storeDirectory().appendingPathComponent("EmergencyCard.store")
            configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
