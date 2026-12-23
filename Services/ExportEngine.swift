import SwiftUI
import EmergencyCore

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
    /// Always laid out for the standard clock and two notifications, the most restrictive case, so the
    /// wallpaper stays clear of system UI whichever clock style the user later picks.
    static func lockScreenPNG(_ ctx: Context) throws -> Data {
        let content = try content(ctx)
        let zone = SafeZone.make(profile: ctx.profile, clock: .standard, notifications: 2)
        let renderer = ImageRenderer(content: LockScreenCanvasView(content: content, theme: ctx.theme, zone: zone, face: ctx.face))
        renderer.scale = ctx.profile.pixelScale
        renderer.isOpaque = true
        guard let png = renderer.uiImage?.pngData() else { throw ExportError.renderFailed }
        return png
    }

    static func qrCardPNG(_ ctx: Context) throws -> Data {
        let payload = QRPayloadBuilder.build(from: ctx.snapshot)
        guard !payload.overBudget else { throw ExportError.qrTooLarge }
        let renderer = ImageRenderer(content: QRCardView(payload: payload, theme: ctx.theme))
        renderer.scale = 3
        guard let png = renderer.uiImage?.pngData() else { throw ExportError.renderFailed }
        return png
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

    /// Temp file for ShareLink / Files. The caller deletes it after sharing.
    static func writeTemp(_ data: Data, name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
