import SwiftUI
import EmergencyCore

struct ExportView: View {
    let profile: Profile

    @State private var exports = 0
    @State private var status: LocalizedStringResource?
    @State private var pdfURL: URL?
    @State private var nfc = NFCWriter()

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: DesignTokens.Space.x2) {
                    row("ArtPhone", "Lock screen picture", "Sized for this iPhone", "Save to Photos") {
                        await save { try ExportEngine.lockScreenPNG($0) }
                    }
                    row("ArtCard", "QR card", "Any camera reads it, no app needed", "Save to Photos") {
                        await save { try ExportEngine.qrCardPNG($0) }
                    }
                    row("ArtShield", "Wallet-size card to print", "Fold, cut and keep in your wallet", "Make PDF") {
                        makePDF()
                    }
                    if NFCWriter.isAvailable {
                        row("ArtCard", "NFC tag or bracelet", "Anyone who taps the tag can read it", "Write tag") {
                            writeTag()
                        }
                    }
                    if let pdfURL {
                        ShareLink(item: pdfURL) { Label("Share or print the PDF", systemImage: "square.and.arrow.up") }
                            .padding()
                            .transition(.scale.combined(with: .opacity))
                    }
                    if let status {
                        Label { Text(status) } icon: { Image(systemName: "checkmark.circle").symbolEffect(.bounce, value: exports) }
                            .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                            .padding()
                    }
                    Text("To set it as your wallpaper: open Photos, choose the picture, tap Share, then Use as Wallpaper.")
                        .font(DesignTokens.Typeface.ui(14)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    NavigationLink("Show it with a travel Focus") { FocusGuideView() }
                        .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                }
                .padding(DesignTokens.Grid.margin)
                .animation(DesignTokens.Motion.reveal, value: pdfURL)
            }
        }
        .navigationTitle("Save it")
        .sensoryFeedback(DesignTokens.Haptic.exportComplete.feedback, trigger: exports)
        .promptsForReview(successfulExports: exports)
        .onDisappear { if let pdfURL { try? FileManager.default.removeItem(at: pdfURL) } }
    }

    private func row(_ art: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey,
                     _ action: LocalizedStringKey, run: @escaping () async -> Void) -> some View {
        HStack(spacing: DesignTokens.Space.x2) {
            Image(art).resizable().scaledToFit().frame(width: 64, height: 64).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(DesignTokens.Typeface.ui(17, weight: .bold))
                Text(detail).font(DesignTokens.Typeface.ui(13)).foregroundStyle(.secondary)
                Button(action) { Task { await run() } }
                    .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                    .buttonStyle(.bordered)
            }
            Spacer(minLength: 0)
        }
        .padding(DesignTokens.Space.x2)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
    }

    /// The owner's own screen, so the wallpaper is pixel-exact.
    private var thisDevice: LockScreenProfile {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard let screen = scene?.screen else { return .standard }
        return LockScreenProfile(id: "this", name: "This iPhone", width: screen.bounds.width,
                                 height: screen.bounds.height, pixelScale: screen.scale)
    }

    private func exportContext() throws -> ExportEngine.Context {
        let glossary = try GlossaryStore.bundled()
        return ExportEngine.Context(input: profile.cardInput, theme: profile.theme, face: profile.face,
                                    profile: thisDevice, glossary: glossary,
                                    directory: try? EmergencyNumberDirectory.bundled(),
                                    snapshot: profile.triageSnapshot(glossary: glossary))
    }

    private func save(_ make: @MainActor (ExportEngine.Context) throws -> Data) async {
        do {
            let data = try make(exportContext())
            try await PhotoSaver.savePNG(data)
            status = "Saved to Photos."
            exports += 1
        } catch { handle(error) }
    }

    private func makePDF() {
        do {
            pdfURL = try ExportEngine.writeTemp(ExportEngine.cr80PDF(exportContext()), name: "EmergencyCard.pdf")
            status = "PDF ready."
            exports += 1
        } catch { handle(error) }
    }

    private func writeTag() {
        do { nfc.write(try exportContext().snapshot) } catch { handle(error) }
    }

    private func handle(_ error: any Error) {
        switch error {
        case ExportEngine.ExportError.languageNotReviewed:
            status = "That language is waiting for a translator's review."
        case ExportEngine.ExportError.qrTooLarge:
            status = "Too much for a QR code. Shorten the allergy list."
        case PhotoSaver.SaveError.denied:
            status = "Allow adding to Photos in iOS Settings, then try again."
        default:
            status = "That didn't work. Try again."
        }
    }
}
