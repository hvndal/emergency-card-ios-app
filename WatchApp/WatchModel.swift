import Observation
@preconcurrency import WatchConnectivity
import WidgetKit
import EmergencyCore

/// Keeps the last summary the iPhone sent, so the card works on the wrist without the phone nearby.
@MainActor @Observable
final class WatchModel: NSObject, WCSessionDelegate {
    private(set) var snapshot: TriageSnapshot?

    override init() {
        super.init()
        snapshot = SnapshotStore.defaultFileURL().flatMap(SnapshotStore.read(from:))
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-data") {   // screenshots only
            // In the Watch's language, as the iPhone would send it.
            let glossary = try? GlossaryStore.bundled()
            func terms(_ section: GlossaryStore.Section, _ ids: [String]) -> [String] {
                glossary?.summary(section, ids: ids, typed: [], language: Locale.current.identifier(.bcp47),
                                  aliasLanguages: []).full ?? ids
            }
            snapshot = TriageSnapshot(
                profileID: UUID(), title: "Alex", bloodType: "O+", allergies: terms(.allergy, ["penicillin", "peanuts"]),
                conditions: terms(.condition, ["type1_diabetes"]), medications: [], contactName: "Sam",
                contactPhone: "+44 7700 900123", destinationRegion: "JP", isOrganDonor: true,
                hasDirective: false, updatedAt: .now)
            return
        }
        #endif
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Runs when the system wakes the app with a new summary from the iPhone, so the complication never keeps
    /// old or deleted details until someone happens to open the app.
    func receivePending() async {
        guard WCSession.isSupported() else { return }
        // Delivery follows activation. Wait for both, but never hold the background task open for long.
        var tries = 0
        while tries < 50, WCSession.default.activationState != .activated || WCSession.default.hasContentPending {
            try? await Task.sleep(for: .milliseconds(100))
            tries += 1
        }
        if let data = WCSession.default.receivedApplicationContext["snapshot"] as? Data { apply(data) }
    }

    private func apply(_ data: Data) {
        let received = SnapshotStore.decode(data)
        snapshot = received
        if let url = SnapshotStore.defaultFileURL() {
            if let received {
                try? SnapshotStore.write(received, to: url)
            } else {
                try? FileManager.default.removeItem(at: url)   // the owner turned sharing off
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
                             error: (any Error)?) {
        guard let data = session.receivedApplicationContext["snapshot"] as? Data else { return }
        Task { @MainActor in self.apply(data) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let data = context["snapshot"] as? Data else { return }
        Task { @MainActor in self.apply(data) }
    }
}
