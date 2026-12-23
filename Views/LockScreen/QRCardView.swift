import SwiftUI
import EmergencyCore

/// The Wallet-style QR card (342 x 216, rendered at 3x). Saved to Photos: a real Wallet pass needs a
/// signed .pkpass, which an offline app cannot produce, so this is an image the user can also add to
/// Wallet-adjacent places (Photos widget, Lock Screen photo, Files).
struct QRCardView: View {
    let payload: QRPayloadBuilder.Result
    let theme: CardThemeID

    var body: some View {
        let c = theme.colors
        ZStack(alignment: .topLeading) {
            c.background
            HStack(alignment: .top, spacing: 16) {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.chip)
                    .fill(Color.white)
                    .frame(width: 136, height: 136)
                    .overlay {
                        if let img = QRImage.make(text: payload.text, pixelSide: 330) {
                            Image(uiImage: img).interpolation(.none).resizable().padding(10)
                        }
                    }
                VStack(alignment: .leading, spacing: 6) {
                    Text("EMERGENCY CARD")
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.2)
                        .foregroundStyle(c.inkSecondary)
                    Text("Scan with any camera")
                        .font(DesignTokens.Typeface.display(20, relativeTo: .title3))
                        .foregroundStyle(c.ink)
                    Text("Plain-text medical details. Works offline. No app needed.")
                        .font(DesignTokens.Typeface.ui(11, weight: .medium))
                        .foregroundStyle(c.inkSecondary)
                }
            }
            .padding(.horizontal, 20).padding(.top, 20)
            Text("Never add a passport number, home address or insurance ID to a QR code on a locked screen.")
                .font(DesignTokens.Typeface.ui(9.5, weight: .bold))
                .foregroundStyle(c.alert)
                .padding(10)
                .frame(width: 302, alignment: .leading)
                .background(c.surface, in: RoundedRectangle(cornerRadius: 8))
                .offset(x: 20, y: 168)
        }
        .frame(width: 342, height: 216)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .environment(\.cardTheme, theme)
    }
}
