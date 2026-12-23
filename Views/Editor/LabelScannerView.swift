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
    @State private var match: DrugEntry?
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
                        if let hit = transcripts.lazy.compactMap({ Self.drugs?.lookup($0) }).first { match = hit }
                    } onTap: { word in
                        tapped = word
                        match = Self.drugs?.lookup(word)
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

    @ViewBuilder
    private var result: some View {
        VStack(spacing: DesignTokens.Space.x1) {
            if let match {
                Text("\(match.brand) is \(match.displayName)").font(DesignTokens.Typeface.ui(17, weight: .bold))
                DrugNotes(drug: match)
                Button("Add this medicine") { onPick(match.brand, match.displayName); dismiss() }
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
        if drug.ambiguous { note("This name can mean different medicines. Check the ingredient on your pack.") }
        if drug.controlled { note("Restricted in some countries. Check the rules before you travel.") }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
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
