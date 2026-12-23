import SwiftUI
import EmergencyCore

/// The lock-screen settings chosen in the preview. The saved picture follows them.
enum LockScreenChoices {
    static let clock = "lockscreen.clock"
    static let notifications = "lockscreen.notifications"
    static let widgetRow = "lockscreen.widgetRow"

    /// Notifications are always given room for at least two, everywhere the card is drawn.
    static let notificationRange = 2...4
    static func effectiveNotifications(_ count: Int) -> Int {
        min(max(count, notificationRange.lowerBound), notificationRange.upperBound)
    }

    /// Why nothing was saved, with advice the owner can still follow.
    static func overflowMessage(notifications: Int) -> LocalizedStringResource {
        effectiveNotifications(notifications) > notificationRange.lowerBound
            ? "This doesn't fit in the safe area. Use the compact clock, show fewer notifications, or shorten the allergy list."
            : "This doesn't fit in the safe area. Use the compact clock or shorten the allergy list."
    }
}

extension LayoutPlan {
    /// What the preview and the save message say about blocks left off the wallpaper. The QR card is only
    /// promised for what its code really holds.
    func leftOffMessages(code: QRPayloadBuilder.Result) -> [LocalizedStringResource] {
        let missing = QRPayloadBuilder.missing(dropped, from: code)
        let covered = dropped.filter { !missing.contains($0) }
        var lines: [LocalizedStringResource] = []
        if !covered.isEmpty {
            lines.append("Left off the wallpaper to stay clear of the clock and notifications: \(covered.map(\.displayName).formatted(.list(type: .and))). The QR card carries them too.")
        }
        if !missing.isEmpty {
            lines.append("Not on the wallpaper or the QR card: \(missing.map(\.displayName).formatted(.list(type: .and))). Shorten these to fit.")
        }
        return lines
    }
}

extension LockScreenProfile {
    /// This iPhone's own screen, so previews and pictures match it exactly.
    @MainActor static var thisDevice: LockScreenProfile {
        let screen = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
        guard let screen else { return .standard }
        return LockScreenProfile(id: "this", name: "This iPhone", width: screen.bounds.width,
                                 height: screen.bounds.height, pixelScale: screen.scale)
    }
}

extension QRPayloadBuilder {
    /// The on-screen name of a field the QR code or tag had to leave out.
    static func fieldName(_ key: String) -> String {
        switch key {
        case "conditions": String(localized: "Medical conditions")
        case "medications": String(localized: "Medicines")
        case "contact": String(localized: "Emergency contact")
        case "donor": String(localized: "Organ donor")
        default: String(localized: "Notes")
        }
    }

    static func fieldNames(_ keys: [String]) -> String {
        keys.map(fieldName).formatted(.list(type: .and))
    }
}

extension QRPayloadBuilder.Result {
    /// What the QR card or tag had to leave off or cut short.
    var fitMessages: [LocalizedStringResource] {
        var lines: [LocalizedStringResource] = []
        if !droppedFields.isEmpty { lines.append("Left off to fit: \(QRPayloadBuilder.fieldNames(droppedFields)).") }
        if !truncatedFields.isEmpty { lines.append("Shortened to fit: \(QRPayloadBuilder.fieldNames(truncatedFields)).") }
        return lines
    }
}

/// Builds the 3-piece trip kit, entirely on device: lock-screen PNG, QR card PNG, CR80 print PDF.
@MainActor
enum ExportEngine {
    enum ExportError: Error, Equatable {
        case languageNotReviewed(String)
        case renderFailed
        case qrTooLarge
        case doesNotFit
        case cardTooSmall(front: Bool, back: Bool)
    }

    struct Context {
        let input: CardInput
        let theme: CardThemeID
        let face: CardFace
        let profile: LockScreenProfile
        let clock: ClockStyle
        let notifications: Int
        let widgetRow: Bool
        let glossary: GlossaryStore
        let directory: EmergencyNumberDirectory?
        let snapshot: TriageSnapshot
    }

    private static func content(_ ctx: Context) throws -> CardContent {
        let content = CardContentBuilder.make(ctx.input, glossary: ctx.glossary, directory: ctx.directory)
        if content.plan.isDual {
            guard ReleaseGate.isShippable(language: content.plan.primaryLanguage, glossary: ctx.glossary) else {
                throw ExportError.languageNotReviewed(content.plan.primaryLanguage)
            }
        }
        return content
    }

    /// Native resolution: logical profile size x the device's real pixel scale (e.g. 1206 x 2622).
    /// Laid out for the clock and widget row chosen in the preview, with room for at least two
    /// notifications. Returns the layout plan so the caller can say what had to be left off. A picture that
    /// would cut off numbers, allergies or blood type is never produced.
    static func lockScreenPNG(_ ctx: Context) throws -> (data: Data, plan: LayoutPlan?) {
        let content = try content(ctx)
        let zone = SafeZone.make(profile: ctx.profile, clock: ctx.clock,
                                 notifications: LockScreenChoices.effectiveNotifications(ctx.notifications),
                                 widgetRow: ctx.widgetRow)
        let recorder = PlanRecorder()
        let renderer = ImageRenderer(content: LockScreenCanvasView(content: content, theme: ctx.theme, zone: zone,
                                                                  face: ctx.face, recorder: recorder))
        renderer.scale = ctx.profile.pixelScale
        renderer.isOpaque = true
        guard let png = renderer.uiImage?.pngData() else { throw ExportError.renderFailed }
        if recorder.plan?.overflows == true { throw ExportError.doesNotFit }
        return (png, recorder.plan)
    }

    /// Also returns the code's contents, so the caller can say what didn't fit.
    static func qrCardPNG(_ ctx: Context) throws -> (data: Data, code: QRPayloadBuilder.Result) {
        let payload = QRPayloadBuilder.build(from: ctx.snapshot)
        guard !payload.overBudget else { throw ExportError.qrTooLarge }
        // The second language only when a translator has approved it, as everywhere else.
        let language = ctx.input.destinationLanguage.flatMap {
            ReleaseGate.isShippable(language: $0, glossary: ctx.glossary) ? $0 : nil
        } ?? ctx.input.homeLanguage
        let emergency = ctx.glossary.ui("emergency", language: language)?.text ?? "Emergency"
        let renderer = ImageRenderer(content: QRCardView(payload: payload, theme: ctx.theme,
                                                         emergencyWord: emergency, language: language))
        renderer.scale = 3
        guard let png = renderer.uiImage?.pngData() else { throw ExportError.renderFailed }
        return (png, payload)
    }

    struct PrintedCard {
        let data: Data
        /// False when the details are too long for any QR code, so the card is printed without one.
        let hasCode: Bool
        let code: QRPayloadBuilder.Result
    }

    /// Vector PDF (text stays selectable and prints sharp). Print on White or High Contrast to save ink.
    /// Type steps down until both faces fit; a card that would cut anything off is never produced.
    static func cr80PDF(_ ctx: Context) throws -> PrintedCard {
        let content = try content(ctx)
        let payload = QRPayloadBuilder.build(from: ctx.snapshot)
        let code = payload.overBudget ? nil : QRImage.make(text: payload.text, pixelSide: 600)
        let fits = { (isBack: Bool, scale: CGFloat) in
            height(CR80SheetView.Face(content: content, theme: ctx.theme, isBack: isBack,
                                      code: isBack ? code : nil, scale: scale)) <= CGFloat(CR80.heightPoints) + 0.5
        }
        guard let scale = [1, 0.85, 0.72].first(where: { fits(false, $0) && fits(true, $0) }) else {
            // Say which side is too full, so the owner knows what to shorten.
            throw ExportError.cardTooSmall(front: !fits(false, 0.72), back: !fits(true, 0.72))
        }
        let renderer = ImageRenderer(content: CR80SheetView(content: content, code: code, theme: ctx.theme, scale: scale))
        let data = NSMutableData()
        var succeeded = false
        renderer.render { size, draw in
            guard let consumer = CGDataConsumer(data: data as CFMutableData) else { return }
            var box = CGRect(origin: .zero, size: size)
            guard let pdf = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            pdf.beginPDFPage(nil)
            draw(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
            succeeded = true
        }
        guard succeeded else { throw ExportError.renderFailed }
        return PrintedCard(data: data as Data, hasCode: code != nil, code: payload)
    }

    /// The height a face needs at its printed width, measured off screen.
    private static func height(_ face: CR80SheetView.Face) -> CGFloat {
        let width = CGFloat(CR80.widthPoints)
        let renderer = ImageRenderer(content: face.frame(width: width).fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(.large))
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)
        var needed = CGFloat.infinity
        renderer.render { size, _ in needed = size.height }
        return needed
    }

    static let pdfName = "EmergencyCard.pdf"

    /// Temp file for ShareLink / Files. It stays while the app runs, so the share link keeps working.
    static func writeTemp(_ data: Data, name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    /// Called at launch: a printable card holds medical details and shouldn't outlive its use.
    static func removeTemporaryFiles() {
        try? FileManager.default.removeItem(at: FileManager.default.temporaryDirectory.appendingPathComponent(pdfName))
    }
}
