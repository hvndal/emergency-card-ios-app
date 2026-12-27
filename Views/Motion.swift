import SwiftUI

extension View {
    /// Paper texture from `Paper.metal`. Static, so it costs nothing to keep on screen.
    func paperGrain(_ strength: Double = 0.09) -> some View {
        colorEffect(ShaderLibrary.paperGrain(.float(strength)))
    }
}

/// Illustration that gently "boils" like a flip-book. Still under Reduce Motion.
struct BoilingArt: View {
    let name: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.16)) { context in
            let frame = reduceMotion ? 0 : Int(context.date.timeIntervalSinceReferenceDate / 0.16) % 3
            Image(name)
                .resizable()
                .scaledToFit()
                .distortionEffect(ShaderLibrary.crayonBoil(.float(Float(frame)), .float(reduceMotion ? 0 : 2.2)),
                                  maxSampleOffset: CGSize(width: 3, height: 3))
        }
        .accessibilityHidden(true)
    }
}

/// The icon's "ringing" wiggle, played when a screen appears.
struct Ring: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let trigger: Int

    func body(content: Content) -> some View {
        let still = reduceMotion      // read here: the animator's closure isn't on the main actor
        return content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, angle in
            view.rotationEffect(.degrees(still ? 0 : angle))
        } keyframes: { _ in
            SpringKeyframe(-7, duration: 0.12)
            SpringKeyframe(6, duration: 0.12)
            SpringKeyframe(-4, duration: 0.12)
            SpringKeyframe(0, duration: 0.3)
        }
    }
}

/// A small spring under the finger, for chips. A new press takes over mid-bounce.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.45), value: configuration.isPressed)
    }
}

/// Big friendly primary button that squashes when pressed.
struct SquishButtonStyle: ButtonStyle {
    var fill = Color.brand

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignTokens.Typeface.ui(17, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(DesignTokens.Motion.reveal, value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: configuration.isPressed) { _, down in down }
    }
}

/// White in light mode, black in dark mode. The card keeps its own theme.
struct AppBackground: View {
    var body: some View {
        Color(.systemBackground).ignoresSafeArea()
    }
}
