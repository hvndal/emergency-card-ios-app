import SwiftUI

extension View {
    /// Paper texture from `Paper.metal`. Static, so it costs nothing to keep on screen.
    func paperGrain(_ strength: Double = 0.09) -> some View {
        colorEffect(ShaderLibrary.paperGrain(.float(strength)))
    }
}

/// Illustration that "boils" like a flip-book for two seconds as it arrives, then holds still: nothing
/// keeps moving beside text someone is reading. Still from the start under Reduce Motion.
struct BoilingArt: View {
    let name: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        Group {
            if settled || reduceMotion {
                drawing(frame: 0, amount: 0)
            } else {
                TimelineView(.periodic(from: .now, by: 0.16)) { context in
                    drawing(frame: Int(context.date.timeIntervalSinceReferenceDate / 0.16) % 3, amount: 2.2)
                }
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            settled = true
        }
        .accessibilityHidden(true)
    }

    private func drawing(frame: Int, amount: Float) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .distortionEffect(ShaderLibrary.crayonBoil(.float(Float(frame)), .float(amount)),
                              maxSampleOffset: CGSize(width: 3, height: 3))
    }
}

/// Shrinks a little under the finger and returns, without bounce. Not under Reduce Motion, where the
/// press dims instead.
private struct PressResponse: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let pressed: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed && !reduceMotion ? DesignTokens.Motion.press : 1)
            .opacity(pressed && reduceMotion ? 0.7 : 1)
            .animation(DesignTokens.Motion.quick, value: pressed)
    }
}

/// Press feedback for chips.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(PressResponse(pressed: configuration.isPressed))
    }
}

/// Big friendly primary button.
struct SquishButtonStyle: ButtonStyle {
    var fill = Color.brand

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignTokens.Typeface.ui(17, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: Capsule())
            .modifier(PressResponse(pressed: configuration.isPressed))
    }
}

/// White in light mode, black in dark mode. The card keeps its own theme.
struct AppBackground: View {
    var body: some View {
        Color(.systemBackground).ignoresSafeArea()
    }
}
