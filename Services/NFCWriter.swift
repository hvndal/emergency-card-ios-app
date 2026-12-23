@preconcurrency import CoreNFC
import EmergencyCore

/// Writes the same plain-text summary as the QR card onto a blank NFC tag or bracelet. Any phone that
/// reads the tag can see it, which is the point; the export screen says so.
///
/// Uses the tag reader session: the only NFC entitlement value App Store Connect accepts is "TAG".
final class NFCWriter: NSObject, NFCTagReaderSessionDelegate, @unchecked Sendable {
    static var isAvailable: Bool { NFCTagReaderSession.readingAvailable }

    // Only touched on the main queue: `write` is main-actor and the session delivers there.
    private var session: NFCTagReaderSession?
    private var snapshot: TriageSnapshot?

    @MainActor
    func write(_ snapshot: TriageSnapshot) {
        guard Self.isAvailable,
              let session = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693], delegate: self, queue: .main)
        else { return }
        self.snapshot = snapshot
        session.alertMessage = String(localized: "Hold the top of your iPhone near the tag.")
        self.session = session
        session.begin()
    }

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: any Error) {
        self.session = nil
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard tags.count == 1, let first = tags.first, let snapshot else {
            session.alertMessage = String(localized: "Hold just one tag near the phone.")
            session.restartPolling()
            return
        }
        nonisolated(unsafe) let found = first
        nonisolated(unsafe) let active = session
        active.connect(to: found) { error in
            guard error == nil, let ndef = Self.ndefTag(found) else {
                return Self.fail(active, String(localized: "Couldn't connect to the tag."))
            }
            nonisolated(unsafe) let tag = ndef
            tag.queryNDEFStatus { status, capacity, error in
                guard error == nil, status == .readWrite else {
                    return Self.fail(active, String(localized: "This tag is locked or not supported."))
                }
                let payload = QRPayloadBuilder.build(from: snapshot,
                                                     byteBudget: min(QRPayloadBuilder.defaultByteBudget, capacity - 12))
                guard !payload.overBudget,
                      let record = NFCNDEFPayload.wellKnownTypeTextPayload(string: payload.text,
                                                                           locale: Locale(identifier: "en"))
                else {
                    return Self.fail(active, String(localized: "This tag is too small. Use a larger one, such as NTAG216."))
                }
                tag.writeNDEF(NFCNDEFMessage(records: [record])) { error in
                    guard error == nil else { return Self.fail(active, String(localized: "Writing failed. Try again.")) }
                    var message = String(localized: "Tag written.")
                    if !payload.droppedFields.isEmpty {
                        let names = payload.droppedFields.map(QRPayloadBuilder.fieldName).formatted(.list(type: .and))
                        message += " " + String(localized: "Left off to fit: \(names).")
                    }
                    active.alertMessage = message
                    active.invalidate()
                }
            }
        }
    }

    private static func ndefTag(_ tag: NFCTag) -> (any NFCNDEFTag)? {
        switch tag {
        case .miFare(let t): t       // NTAG stickers and bracelets
        case .iso15693(let t): t
        case .iso7816(let t): t
        case .feliCa(let t): t
        @unknown default: nil
        }
    }

    private static func fail(_ session: NFCTagReaderSession, _ message: String) {
        session.invalidate(errorMessage: message)
    }
}
