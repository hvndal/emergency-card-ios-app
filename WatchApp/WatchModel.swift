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
            snapshot = TriageSnapshot(
                profileID: UUID(), title: "Alex", bloodType: "O+", allergies: ["Penicillin", "Peanuts"],
                conditions: ["Type 1 diabetes"], medications: [], contactName: "Sam",
                contactPhone: "+44 7700 900123", destinationRegion: "JP", isOrganDonor: true,
                hasDirective: false, updatedAt: .now)
            return
        }
        #endif
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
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
