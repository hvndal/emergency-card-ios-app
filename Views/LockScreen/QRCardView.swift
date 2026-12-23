import SwiftUI
import EmergencyCore

/// The Wallet-style QR card (342 x 216, rendered at 3x). Saved to Photos: a real Wallet pass needs a
/// signed .pkpass, which an offline app cannot produce, so this is an image the user can also add to
/// Wallet-adjacent places (Photos widget, Lock Screen photo, Files).
///
/// Everything on it is read by a stranger, so advice for the owner lives in the app, not on the card.
struct QRCardView: View {
    let payload: QRPayloadBuilder.Result
    let theme: CardThemeID
    /// "Emergency" in the card's large language, for a responder who can't read the owner's.
    let emergencyWord: String
    let language: String

    var body: some View {
        let c = theme.colors
        ZStack {
            c.background
            HStack(alignment: .center, spacing: 16) {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.chip)
                    .fill(Color.white)
                    .frame(width: 148, height: 148)
                    .overlay {
                        if let img = QRImage.make(text: payload.text, pixelSide: 390) {
                            Image(uiImage: img).interpolation(.none).resizable().padding(10)
                        }
                    }
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "SOS · \(emergencyWord.uppercased(with: Locale(identifier: language)))")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(ScriptFamily.resolve(language).allowsTracking ? 1.2 : 0)
                        .foregroundStyle(c.alert)
                    Text("Scan with any camera")
                        .font(DesignTokens.Typeface.display(20, relativeTo: .title3))
                        .foregroundStyle(c.ink)
                    Text("Plain-text medical details. Works offline. No app needed.")
                        .font(DesignTokens.Typeface.ui(11, weight: .medium))
                        .foregroundStyle(c.inkSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 20)
        }
        .frame(width: 342, height: 216)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .environment(\.cardTheme, theme)
        .dynamicTypeSize(.large)
    }
}
