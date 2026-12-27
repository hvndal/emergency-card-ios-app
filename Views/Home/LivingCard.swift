import SwiftUI
import EmergencyCore

/// The card as a thing you can hold: it leans under a finger and turns over to its QR code.
struct LivingCard<Front: View, Back: View>: View {
    @Binding var flipped: Bool
    /// Off when the screen scrolls (very large text), so dragging over the card still scrolls.
    let leans: Bool
    let cornerRadius: CGFloat
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var drag = CGSize.zero
    @State private var appeared = false

    /// Degrees of lean, a few at most.
    private var lean: CGSize {
        guard leans, !reduceMotion else { return .zero }
        func limit(_ points: CGFloat) -> CGFloat { min(max(points / 14, -9), 9) }
        return CGSize(width: limit(drag.width), height: limit(drag.height))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            side(front, showing: !flipped, away: 90)
            side(back, showing: flipped, away: -90)
        }
        .overlay {
            // A soft sheen that follows the finger.
            LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                           startPoint: UnitPoint(x: 0.1 + lean.width / 14, y: 0),
                           endPoint: UnitPoint(x: 0.9 + lean.width / 14, y: 1))
                .clipShape(shape)
                .blendMode(.softLight)
                .opacity(lean == .zero ? 0 : 1)
                .allowsHitTesting(false)
        }
        .rotation3DEffect(.degrees(Double(lean.width)), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(Double(-lean.height)), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .animation(.spring(duration: 0.35, bounce: 0.4), value: drag)
        .shadow(color: .black.opacity(0.16), radius: 16, x: -lean.width, y: 9 - lean.height)
        .scaleEffect(appeared || reduceMotion ? 1 : 0.94)
        .opacity(appeared || reduceMotion ? 1 : 0)
        .onAppear { withAnimation(DesignTokens.Motion.reveal) { appeared = true } }
        .contentShape(shape)
        .onTapGesture { flipped.toggle() }
        .gesture(DragGesture(minimumDistance: 10).updating($drag) { value, state, _ in state = value.translation },
                 isEnabled: leans)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: flipped)
        .sensoryFeedback(.selection, trigger: drag != .zero) { _, held in held }
    }

    /// Each face turns edge-on before the other comes round; with Reduce Motion they cross-fade.
    private func side(_ face: some View, showing: Bool, away: Double) -> some View {
        let half = 0.17
        let turn: Animation = reduceMotion ? .easeInOut(duration: 0.25)
            : showing ? .easeOut(duration: half).delay(half) : .easeIn(duration: half)
        return face
            .opacity(reduceMotion && !showing ? 0 : 1)
            .rotation3DEffect(.degrees(showing || reduceMotion ? 0 : away), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .animation(turn, value: showing)
            .allowsHitTesting(showing)
    }
}

/// The back of the card: the QR code a responder can scan straight off this screen.
struct CardBack: View {
    let payload: QRPayloadBuilder.Result?
    let theme: CardThemeID
    let emergencyWord: String
    let language: String

    @State private var code: UIImage?

    var body: some View {
        let colors = theme.colors
        VStack(spacing: DesignTokens.Space.x2) {
            Text(verbatim: "SOS · \(emergencyWord.uppercased(with: Locale(identifier: language)))")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(colors.alert)
            if let payload, payload.overBudget {
                Text("Too much for a QR code. Shorten the allergy list.")
                    .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                    .foregroundStyle(colors.ink)
            } else {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.chip)
                    .fill(Color.white)
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        if let code { Image(uiImage: code).interpolation(.none).resizable().padding(10) }
                    }
                Text("Scan with any camera")
                    .font(DesignTokens.Typeface.display(20, relativeTo: .title3))
                    .foregroundStyle(colors.ink)
                Text("Plain-text medical details. Works offline. No app needed.")
                    .font(DesignTokens.Typeface.ui(12, weight: .medium))
                    .foregroundStyle(colors.inkSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding(DesignTokens.Space.x3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(colors.background)
        .dynamicTypeSize(.large)
        .task(id: payload?.text) {
            code = payload.flatMap { $0.overBudget ? nil : QRImage.make(text: $0.text, pixelSide: 600) }
        }
    }
}
