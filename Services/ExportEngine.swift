import SwiftUI
import EmergencyCore

/// The lock-screen settings chosen in the preview. The saved picture follows them.
enum LockScreenChoices {
    static let clock = "lockscreen.clock"
    static let notifications = "lockscreen.notifications"
    static let widgetRow = "lockscreen.widgetRow"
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
}

/// Builds the 3-piece trip kit, entirely on device: lock-screen PNG, QR card PNG, CR80 print PDF.
@MainActor
enum ExportEngine {
    enum ExportError: Error, Equatable {
        case languageNotReviewed(String)
        case renderFailed
        case qrTooLarge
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
    /// notifications. Returns the layout plan so the caller can say what had to be left off.
    static func lockScreenPNG(_ ctx: Context) throws -> (data: Data, plan: LayoutPlan?) {
        let content = try content(ctx)
        let zone = SafeZone.make(profile: ctx.profile, clock: ctx.clock,
                                 notifications: max(2, ctx.notifications), widgetRow: ctx.widgetRow)
        let recorder = PlanRecorder()
        let renderer = ImageRenderer(content: LockScreenCanvasView(content: content, theme: ctx.theme, zone: zone,
                                                                  face: ctx.face, recorder: recorder))
        renderer.scale = ctx.profile.pixelScale
        renderer.isOpaque = true
        guard let png = renderer.uiImage?.pngData() else { throw ExportError.renderFailed }
        return (png, recorder.plan)
    }

    /// Also returns the fields that didn't fit in the code.
    static func qrCardPNG(_ ctx: Context) throws -> (data: Data, leftOff: [String]) {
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
        return (png, payload.droppedFields)
    }

    /// Vector PDF (text stays selectable and prints sharp). Print on White or High Contrast to save ink.
    static func cr80PDF(_ ctx: Context) throws -> Data {
        let content = try content(ctx)
        let payload = QRPayloadBuilder.build(from: ctx.snapshot)
        let renderer = ImageRenderer(content: CR80SheetView(content: content, payload: payload, theme: ctx.theme))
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
        return data as Data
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
