import WidgetKit
import EmergencyCore

/// Keeps the lock-screen-readable summary (widgets, Control, Watch) in step with the active profile,
/// and deletes it when the user turns that off.
enum WidgetSync {
    static let enabledKey = "widgets.enabled"

    @MainActor
    static func update(_ profile: Profile?) {
        let enabled = UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
        var snapshot: TriageSnapshot?
        if enabled, let profile, let glossary = try? GlossaryStore.bundled() {
            snapshot = profile.triageSnapshot(glossary: glossary)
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
