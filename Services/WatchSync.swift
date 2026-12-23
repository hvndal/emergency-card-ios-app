@preconcurrency import WatchConnectivity

/// Sends the lock-screen summary to the paired Watch. An empty payload clears the Watch.
final class WatchSync: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchSync()
    static let key = "snapshot"

    private let lock = NSLock()
    private var pending: Data?

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ data: Data?) {
        lock.withLock { pending = data ?? Data() }
        flush()
    }

    private func flush() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled,
              let data = lock.withLock({ pending }) else { return }
        try? session.updateApplicationContext([Self.key: data])
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: (any Error)?) {
        flush()
    }
    func sessionWatchStateDidChange(_ session: WCSession) { flush() }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
}
