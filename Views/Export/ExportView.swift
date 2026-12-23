import SwiftUI
import SwiftData
import EmergencyCore

struct ExportView: View {
    let profile: Profile

    @Query private var profiles: [Profile]
    @AppStorage(LockScreenChoices.clock) private var clock: ClockStyle = .standard
    @AppStorage(LockScreenChoices.notifications) private var notifications = 2
    @AppStorage(LockScreenChoices.widgetRow) private var widgetRow = false
    @State private var exports = 0
    @State private var status: [LocalizedStringResource] = []
    @State private var failed = false
    @State private var pdfURL: URL?
    @State private var nfc = NFCWriter()

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: DesignTokens.Space.x2) {
                    if profiles.count > 1 {
                        Label { Text(verbatim: profile.displayName) } icon: { Image(systemName: "person.crop.circle") }
                            .font(DesignTokens.Typeface.ui(17, weight: .bold))
                    }
                    row("ArtPhone", "Lock screen picture", "Sized for this iPhone", "Save to Photos") {
                        await saveLockScreen()
                    }
                    row("ArtCard", "QR card", "Any camera reads it, no app needed", "Save to Photos") {
                        await saveQRCard()
                    }
                    Text("Never add a passport number, home address or insurance ID to a QR code on a locked screen.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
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
                    if !status.isEmpty {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(status.indices, id: \.self) { Text(status[$0]) }
                            }
                        } icon: {
                            Image(systemName: failed ? "exclamationmark.triangle" : "checkmark.circle")
                                .symbolEffect(.bounce, value: exports)
                        }
                        .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                        .foregroundStyle(failed ? Color.red : Color.primary)
                        .padding()
                    }
                    Text("To set it as your wallpaper: open Photos, choose the picture, tap Share, then Use as Wallpaper.")
                        .font(DesignTokens.Typeface.ui(14)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    NavigationLink("Show it with a travel Focus") { FocusGuideView() }
                        .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                        .frame(minHeight: 44)
                }
                .padding(DesignTokens.Grid.margin)
                .animation(DesignTokens.Motion.reveal, value: pdfURL)
            }
        }
        .navigationTitle("Save it")
        .sensoryFeedback(DesignTokens.Haptic.exportComplete.feedback, trigger: exports)
        .promptsForReview(successfulExports: exports)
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

    private func exportContext() throws -> ExportEngine.Context {
        let glossary = try GlossaryStore.bundled()
        return ExportEngine.Context(input: profile.cardInput, theme: profile.theme, face: profile.face,
                                    profile: .thisDevice, clock: clock, notifications: notifications,
                                    widgetRow: widgetRow, glossary: glossary,
                                    directory: try? EmergencyNumberDirectory.bundled(),
                                    snapshot: profile.triageSnapshot(glossary: glossary))
    }

    private func saveLockScreen() async {
        do {
            let picture = try ExportEngine.lockScreenPNG(exportContext())
            try await PhotoSaver.savePNG(picture.data)
            var lines: [LocalizedStringResource] = ["Saved to Photos."]
            if let plan = picture.plan {
                if plan.overflows {
                    lines.append("This doesn't fit in the safe area. Use the compact clock, show fewer notifications, or shorten the allergy list.")
                } else if !plan.dropped.isEmpty {
                    lines.append("Left off the wallpaper to stay clear of the clock and notifications: \(plan.dropped.map(\.displayName).formatted(.list(type: .and))). The QR card carries them too.")
                }
            }
            succeed(lines)
        } catch { handle(error) }
    }

    private func saveQRCard() async {
        do {
            let card = try ExportEngine.qrCardPNG(exportContext())
            try await PhotoSaver.savePNG(card.data)
            var lines: [LocalizedStringResource] = ["Saved to Photos."]
            if !card.leftOff.isEmpty {
                let names = card.leftOff.map(QRPayloadBuilder.fieldName).formatted(.list(type: .and))
                lines.append("Left off to fit: \(names).")
            }
            succeed(lines)
        } catch { handle(error) }
    }

    private func makePDF() {
        do {
            pdfURL = try ExportEngine.writeTemp(ExportEngine.cr80PDF(exportContext()), name: ExportEngine.pdfName)
            succeed(["PDF ready."])
        } catch { handle(error) }
    }

    private func writeTag() {
        do { nfc.write(try exportContext().snapshot) } catch { handle(error) }
    }

    private func succeed(_ lines: [LocalizedStringResource]) {
        status = lines
        failed = false
        exports += 1
    }

    private func handle(_ error: any Error) {
        failed = true
        switch error {
        case ExportEngine.ExportError.languageNotReviewed:
            status = ["That language is waiting for a translator's review."]
        case ExportEngine.ExportError.qrTooLarge:
            status = ["Too much for a QR code. Shorten the allergy list."]
        case PhotoSaver.SaveError.denied:
            status = ["Allow adding to Photos in iOS Settings, then try again."]
        default:
            status = ["That didn't work. Try again."]
        }
    }
}
