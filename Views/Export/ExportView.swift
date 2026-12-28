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
    @State private var failures = 0
    /// The rows that have saved, so their buttons show a tick.
    @State private var done: Set<String> = []
    /// The row being made, so its button spins and nothing can be tapped twice.
    @State private var busy: String?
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
                        row("ArtCard", "NFC tag or bracelet", "Anyone who taps the tag can read it", "Write tag", key: "tag") {
                            writeTag()
                        }
                    }
                    if let pdfURL {
                        ShareLink(item: pdfURL) { Label("Share or print the PDF", systemImage: "square.and.arrow.up") }
                            .padding()
                            .transition(.opacity)
                    }
                    if !status.isEmpty {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(status.indices, id: \.self) { Text(status[$0]) }
                            }
                        } icon: {
                            Image(systemName: failed ? "exclamationmark.triangle" : "checkmark.circle")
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
        .sensoryFeedback(.error, trigger: failures)
        .promptsForReview(successfulExports: exports)
    }

    private func row(_ art: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey,
                     _ action: LocalizedStringKey, key: String? = nil,
                     run: @escaping () async -> Void) -> some View {
        HStack(spacing: DesignTokens.Space.x2) {
            Image(art).resizable().scaledToFit().frame(width: 64, height: 64).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(DesignTokens.Typeface.ui(17, weight: .bold))
                Text(detail).font(DesignTokens.Typeface.ui(13)).foregroundStyle(.secondary)
                Button {
                    guard busy == nil else { return }
                    busy = key ?? art
                    Task {
                        await Task.yield()      // lets the spinner show before the picture is drawn
                        let before = exports
                        await run()
                        if exports > before { done.insert(key ?? art) }
                        busy = nil
                    }
                } label: {
                    HStack(spacing: 6) {
                        if busy == (key ?? art) {
                            ProgressView().controlSize(.small)
                        } else if done.contains(key ?? art) {
                            Image(systemName: "checkmark").transition(.opacity)
                        }
                        Text(action)
                    }
                    .animation(DesignTokens.Motion.reveal, value: done)
                }
                    .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                    .buttonStyle(.bordered)
                    .disabled(busy != nil)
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
            let context = try exportContext()
            let picture = try ExportEngine.lockScreenPNG(context)
            try await PhotoSaver.savePNG(picture.data)
            var lines: [LocalizedStringResource] = ["Saved to Photos."]
            if let plan = picture.plan {
                lines += plan.leftOffMessages(code: QRPayloadBuilder.build(from: context.snapshot))
            }
            succeed(lines)
        } catch { handle(error) }
    }

    private func saveQRCard() async {
        do {
            let card = try ExportEngine.qrCardPNG(exportContext())
            try await PhotoSaver.savePNG(card.data)
            succeed(["Saved to Photos."] + card.code.fitMessages)
        } catch { handle(error) }
    }

    private func makePDF() {
        do {
            let card = try ExportEngine.cr80PDF(exportContext())
            pdfURL = try ExportEngine.writeTemp(card.data, name: ExportEngine.pdfName)
            var lines: [LocalizedStringResource] = ["PDF ready."]
            let left = card.code.droppedFields + card.code.truncatedFields
            if !card.hasCode {
                lines.append("The details are too long for a QR code, so the printed card has none.")
            } else if !left.isEmpty {
                lines.append("Not all in the QR code, but printed on the card: \(QRPayloadBuilder.fieldNames(left)).")
            }
            succeed(lines)
        } catch {
            // Never leave an older PDF behind that looks like the new one.
            pdfURL = nil
            handle(error)
        }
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
        failures += 1
        switch error {
        case ExportEngine.ExportError.languageNotReviewed:
            status = ["That language is waiting for a translator's review."]
        case ExportEngine.ExportError.qrTooLarge:
            status = ["Too much for a QR code. Shorten the allergy list."]
        case ExportEngine.ExportError.doesNotFit:
            status = [LockScreenChoices.overflowMessage(notifications: notifications)]
        case ExportEngine.ExportError.cardTooSmall(let front, let back):
            status = []
            if front { status.append("Too much for the front of a wallet card. Shorten the allergy or condition list.") }
            if back { status.append("Too much for the back of a wallet card. Shorten the notes or medicine list.") }
        case PhotoSaver.SaveError.denied:
            status = ["Allow adding to Photos in iOS Settings, then try again."]
        default:
            status = ["That didn't work. Try again."]
        }
    }
}
