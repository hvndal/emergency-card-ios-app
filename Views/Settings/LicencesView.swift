import SwiftUI

/// The bundled fonts' licence asks for the licence to travel with them.
struct LicencesView: View {
    private static let files = ["OFL-Fraunces", "OFL-HankenGrotesk"]

    var body: some View {
        List(Self.files, id: \.self) { name in
            Text(verbatim: text(name)).font(.caption.monospaced())
        }
        .navigationTitle("Licences")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func text(_ name: String) -> String {
        Bundle.main.url(forResource: name, withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? name
    }
}
