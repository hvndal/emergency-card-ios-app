import WidgetKit
import SwiftData
import EmergencyCore

/// Keeps the lock-screen-readable summary (widgets, Control, Watch) in step with one card: the one
/// chosen for this iPhone, else the first. Looking at someone else's card never changes it.
enum WidgetSync {
    static let enabledKey = "widgets.enabled"
    static let profileKey = "widgets.profileID"
    /// Set when a deletion moved widgets to another person, so the card stays named even if only one is left.
    static let namedKey = "widgets.named"

    static func shownProfile(in profiles: [Profile], chosen: String) -> Profile? {
        profiles.first { $0.id.uuidString == chosen } ?? profiles.min { $0.sortIndex < $1.sortIndex }
    }

    @MainActor
    static func update(_ context: ModelContext) {
        let enabled = UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
        let chosen = UserDefaults.standard.string(forKey: profileKey) ?? ""
        let profiles = (try? context.fetch(FetchDescriptor<Profile>())) ?? []
        var snapshot: TriageSnapshot?
        if enabled, let profile = shownProfile(in: profiles, chosen: chosen), let glossary = try? GlossaryStore.bundled() {
            // The name only matters once this iPhone holds, or has held, more than one person's card.
            let named = profiles.count > 1 || UserDefaults.standard.bool(forKey: namedKey)
            snapshot = profile.triageSnapshot(glossary: glossary, language: profile.homeLanguage,
                                              title: named ? profile.displayName : "")
        }
        if let url = SnapshotStore.defaultFileURL() {
            if let snapshot {
                try? SnapshotStore.write(snapshot, to: url)
            } else {
                try? FileManager.default.removeItem(at: url)
            }
        }
        WatchSync.shared.send(snapshot.flatMap { try? SnapshotStore.encode($0) })
        WidgetCenter.shared.reloadAllTimelines()
    }
}
