import SwiftUI
import EmergencyCore

/// Typography + direction helpers for one language on the card.
struct ScriptStyle {
    let language: String
    let script: ScriptFamily
    let direction: TextDirection

    init(language: String) {
        self.language = language
        self.script = ScriptFamily.resolve(language)
        self.direction = LanguageDirection.direction(of: language)
    }

    var layoutDirection: LayoutDirection { direction == .rightToLeft ? .rightToLeft : .leftToRight }

    /// Extra line spacing so marks and stacked diacritics never clip.
    func lineSpacing(forSize size: CGFloat) -> CGFloat { CGFloat(script.lineHeightMultiplier - 1.2) * size }
}

/// One piece of text in the destination language, optionally with the owner's-language caption beneath.
struct BilingualLine: View {
    @Environment(\.cardTheme) private var theme
    let text: LocalizedText
    let primary: ScriptStyle
    let secondary: ScriptStyle?
    var size: CGFloat = 40
    var captionSize: CGFloat = 15
    var weight: Font.Weight = .bold
    var tone: Tone = .ink
    var showsDraftMarker = false

    enum Tone { case ink, alert }

    var body: some View {
        let colors = theme.colors
        VStack(alignment: .leading, spacing: 2) {
            Text(text.primary)
                .font(DesignTokens.Typeface.script(size, weight: weight))
                .lineSpacing(primary.lineSpacing(forSize: size))
                .foregroundStyle(tone == .alert ? colors.alert : colors.ink)
                .environment(\.layoutDirection, primary.layoutDirection)
                .environment(\.locale, Locale(identifier: primary.language))
                // Never cut short: the planner measures the whole entry and reports what doesn't fit.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let caption = text.secondary, let secondary {
                Text(caption)
                    .font(DesignTokens.Typeface.ui(captionSize, weight: .medium))
                    .foregroundStyle(colors.inkSecondary)
                    .environment(\.layoutDirection, secondary.layoutDirection)
                    .environment(\.locale, Locale(identifier: secondary.language))
                    // Leading of the card, so it lines up under the text in both directions.
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if showsDraftMarker && text.isDraft {
                Text("DRAFT TRANSLATION")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(colors.alert)
            }
        }
    }
}

/// Small header label: destination language + home-language caption on one line.
struct SectionLabel: View {
    @Environment(\.cardTheme) private var theme
    let text: LocalizedText
    let primary: ScriptStyle
    let secondary: ScriptStyle?
    var tone: BilingualLine.Tone = .ink

    var body: some View {
        let colors = theme.colors
        HStack(spacing: DesignTokens.Space.x1) {
            if tone == .alert { Circle().fill(colors.alert).frame(width: 10, height: 10) }
            Text(text.primary)
                .font(DesignTokens.Typeface.script(14, weight: .bold))
                .foregroundStyle(tone == .alert ? colors.alert : colors.inkSecondary)
                .environment(\.layoutDirection, primary.layoutDirection)
                .environment(\.locale, Locale(identifier: primary.language))
            if let caption = text.secondary, let secondary {
                Text(secondary.script.allowsTracking
                     ? caption.uppercased(with: Locale(identifier: secondary.language)) : caption)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(secondary.script.allowsTracking ? 0.8 : 0)
                    .foregroundStyle(colors.inkSecondary)
                    .environment(\.layoutDirection, secondary.layoutDirection)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NumbersBlock: View {
    @Environment(\.cardTheme) private var theme
    let chips: [CardContent.NumberChip]
    let primary: ScriptStyle
    let secondary: ScriptStyle?
    var scale: CGFloat = 1

    var body: some View {
        let colors = theme.colors
        let tracked = secondary?.script.allowsTracking ?? true
        HStack(spacing: DesignTokens.Space.x1 + 2) {
            ForEach(chips) { chip in
                HStack(spacing: 10 * scale) {
                    // Digits stay left-to-right in every script.
                    Text(BidiText.isolateLTR(chip.number))
                        .font(DesignTokens.Typeface.display(30 * scale, relativeTo: .title))
                        .foregroundStyle(colors.accent)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(chip.label.primary)
                            .font(DesignTokens.Typeface.script(13 * scale, weight: .bold))
                            .foregroundStyle(colors.ink)
                            .environment(\.locale, Locale(identifier: primary.language))
                        if let caption = chip.label.secondary {
                            Text(tracked ? caption.uppercased(with: secondary.map { Locale(identifier: $0.language) }) : caption)
                                .font(.system(size: 10 * scale, weight: .medium, design: .monospaced))
                                .tracking(tracked ? 0.8 : 0)
                                .foregroundStyle(colors.inkSecondary)
                        }
                    }
                }
                .padding(.horizontal, 14 * scale).padding(.vertical, 9 * scale)
                .background(colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.chip))
                .overlay(RoundedRectangle(cornerRadius: DesignTokens.Radius.chip).stroke(colors.hairline, lineWidth: DesignTokens.Stroke.hairline))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The emergency contact: name and number on one line when they fit, else the number on its own line.
/// The number is isolated left-to-right, so an Arabic or Hebrew name can't reverse its digit groups.
struct ContactLine: View {
    let name: String?
    let phone: String?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(verbatim: [name.map(BidiText.isolateAuto), phone.map(BidiText.isolateLTR)]
                .compactMap { $0 }.joined(separator: "  ·  "))
                .lineLimit(1)
            VStack(alignment: .leading, spacing: 0) {
                if let name { Text(verbatim: BidiText.isolateAuto(name)).fixedSize(horizontal: false, vertical: true) }
                if let phone { Text(verbatim: BidiText.isolateLTR(phone)).lineLimit(1).minimumScaleFactor(0.6) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FaceBadge: View {
    let face: CardFace
    var size: CGFloat = 76

    var body: some View {
        if let name = face.assetName {
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
