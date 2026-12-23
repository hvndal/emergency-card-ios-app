import SwiftUI
import AVFoundation
import VisionKit
import EmergencyCore

/// Live camera text recognition on the device. Frames are never stored or sent; the app only keeps the
/// medicine name the user confirms.
struct LabelScannerView: View {
    /// (name as shown on the label, confirmed generic name or nil)
    let onPick: (String, String?) -> Void

    @Environment(\.dismiss) private var dismiss
    /// The medicine recognised and the text it was found in.
    @State private var match: (drug: DrugEntry, line: String)?
    @State private var tapped: String?
    /// nil until the camera permission is answered.
    @State private var camera: Bool?

    private static let drugs = try? INNIndex.bundled()

    static var isSupported: Bool { DataScannerViewController.isSupported }

    var body: some View {
        NavigationStack {
            Group {
                if camera == true && DataScannerViewController.isAvailable {
                    LiveText { transcripts in
                        // A word the user tapped beats anything found automatically.
                        guard tapped == nil else { return }
                        if let hit = transcripts.lazy.compactMap({ line in Self.drugs?.lookup(line).map { ($0, line) } }).first {
                            match = hit
                        }
                    } onTap: { word in
                        tapped = word
                        match = Self.drugs?.lookup(word).map { ($0, word) }
                    }
                    .ignoresSafeArea(edges: .bottom)
                } else if camera == nil {
                    ProgressView()
                } else {
                    ContentUnavailableView("Camera is off", systemImage: "camera",
                                           description: Text("Allow camera access for Emergency Card in iOS Settings."))
                }
            }
            .safeAreaInset(edge: .bottom) { result }
            .task { camera = await AVCaptureDevice.requestAccess(for: .video) }
            .navigationTitle("Scan a label")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func oneLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// A long block of label text is cut at a word, after it has been checked as a whole.
    private func shortened(_ name: String) -> String {
        guard name.count > 60 else { return name }
        let cut = name.prefix(60)
        return String(cut[..<(cut.lastIndex(of: " ") ?? cut.endIndex)])
    }

    @ViewBuilder
    private var result: some View {
        VStack(spacing: DesignTokens.Space.x1) {
            if let match, let drugs = Self.drugs {
                // The whole line is checked: "Tylenol PM" keeps its name and gets no generic name.
                let pick = drugs.resolve(match.drug, for: oneLine(match.line))
                if let inn = pick.inn {
                    Text("\(pick.name) is \(inn)").font(DesignTokens.Typeface.ui(17, weight: .bold)).lineLimit(3)
                    DrugNotes(drug: match.drug)
                } else {
                    Text(verbatim: pick.name).font(DesignTokens.Typeface.ui(17, weight: .bold)).lineLimit(3)
                    DrugNotes.unclear
                }
                Button("Add this medicine") { onPick(shortened(pick.name), pick.inn); dismiss() }
                    .buttonStyle(SquishButtonStyle(fill: .brandGreen))
                if let tapped {
                    Button("Add as written") { onPick(tapped, nil); dismiss() }
                } else {
                    Text("Wrong one? Tap the right word.").font(.footnote).foregroundStyle(.secondary)
                }
            } else if let tapped {
                Text(tapped).font(DesignTokens.Typeface.ui(17, weight: .bold)).lineLimit(2)
                Button("Add as written") { onPick(tapped, nil); dismiss() }
                    .buttonStyle(SquishButtonStyle(fill: .brandGreen))
            } else {
                Text("Point at the medicine's name, or tap a word.").font(DesignTokens.Typeface.ui(15))
            }
            Text("Check the result with a pharmacist or doctor.").font(.footnote).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(DesignTokens.Space.x2)
        .background(.regularMaterial)
    }
}

/// Safety notes the drug data asks for: brands that differ by country, and medicines some countries restrict.
struct DrugNotes: View {
    let drug: DrugEntry

    var body: some View {
        if drug.ambiguous { Self.unclear }
        if drug.controlled { Self.note("Restricted in some countries. Check the rules before you travel.") }
    }

    static var unclear: some View {
        note("This name can mean different medicines. Check the ingredient on your pack.")
    }

    private static func note(_ text: LocalizedStringKey) -> some View {
        Label { Text(text).foregroundStyle(.secondary) } icon: {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
        }
        .font(.footnote)
    }
}

private struct LiveText: UIViewControllerRepresentable {
    let onText: ([String]) -> Void
    let onTap: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.text()], qualityLevel: .accurate,
                                                recognizesMultipleItems: true, isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        if !scanner.isScanning { try? scanner.startScanning() }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(onText: onText, onTap: onTap) }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onText: ([String]) -> Void
        let onTap: (String) -> Void

        init(onText: @escaping ([String]) -> Void, onTap: @escaping (String) -> Void) {
            self.onText = onText
            self.onTap = onTap
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            onText(transcripts(allItems))
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            onText(transcripts(allItems))
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            if case .text(let text) = item { onTap(text.transcript) }
        }

        private func transcripts(_ items: [RecognizedItem]) -> [String] {
            items.compactMap { if case .text(let text) = $0 { text.transcript } else { nil } }
        }
    }
}
