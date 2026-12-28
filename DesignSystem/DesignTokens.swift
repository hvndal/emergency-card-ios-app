import SwiftUI
import EmergencyCore

// MARK: - Tech-warm minimalism
// White in light mode, black in dark mode, one coral and one sage accent. Swiss 8-pt grid.
// Palettes live in EmergencyCore (testable contrast); this file maps them to SwiftUI.

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

struct ThemeColors: Sendable {
    let background: Color
    let surface: Color
    let ink: Color
    let inkSecondary: Color
    let accent: Color
    let alert: Color
    let hairline: Color

    init(_ p: PaletteSpec) {
        background = Color(hex: p.background)
        surface = Color(hex: p.surface)
        ink = Color(hex: p.ink)
        inkSecondary = Color(hex: p.inkSecondary)
        accent = Color(hex: p.accent)
        alert = Color(hex: p.alert)
        hairline = Color(hex: p.hairline)
    }
}

extension Color {
    /// The logo's coral and sage: the only two brand colours. Everything else is white, black or system greys.
    static let brand = Color(hex: 0xD9694F)
    static let brandGreen = Color(hex: 0x6F9462)
    /// The coral for small text and links: darker on white and lighter on black, for 4.5:1 contrast.
    static let brandText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.91, green: 0.51, blue: 0.42, alpha: 1)
                                           : UIColor(red: 0.70, green: 0.30, blue: 0.21, alpha: 1)
    })
}

extension CardThemeID {
    var colors: ThemeColors { ThemeColors(palette) }

    var displayName: LocalizedStringResource {
        switch self {
        case .paperWhite: "White"
        case .oledObsidian: "Black"
        case .midnightPine: "Pine"
        case .paramedicHighContrast: "High Contrast"
        }
    }
}

extension CardBlockID {
    /// How a block is named to the owner when it is left off the wallpaper.
    var displayName: String {
        switch self {
        case .numbers: String(localized: "emergency numbers")
        case .allergies: String(localized: "allergies")
        case .bloodType: String(localized: "blood type")
        case .conditions: String(localized: "conditions")
        case .medications: String(localized: "medicines")
        case .contact: String(localized: "contact")
        case .notes: String(localized: "notes")
        case .donor: String(localized: "organ donor")
        }
    }
}

extension EnvironmentValues {
    @Entry var cardTheme: CardThemeID = .oledObsidian
}

enum DesignTokens {

    /// 8-pt Swiss baseline. Everything snaps to these.
    enum Space {
        static let half: CGFloat = 4
        static let x1: CGFloat = 8
        static let x2: CGFloat = 16
        static let x3: CGFloat = 24
        static let x4: CGFloat = 32
        static let x6: CGFloat = 48
        static let x8: CGFloat = 64
    }

    enum Grid {
        static let columns = 4
        static let margin: CGFloat = Space.x3
        static let gutter: CGFloat = Space.x2
    }

    enum Radius {
        static let card: CGFloat = 20
        static let control: CGFloat = 14
        static let chip: CGFloat = 12
    }

    enum Stroke {
        static let hairline: CGFloat = 1
    }

    /// Fonts. Fraunces (display) and Hanken Grotesk (UI) are bundled in Resources/Fonts (SIL OFL) and
    /// listed under UIAppFonts. Scripts they don't cover fall back to the system font automatically.
    /// Destination-language text on the card MUST use `script`: system fonts guarantee glyph coverage
    /// for CJK, Arabic, Hebrew and Devanagari.
    enum Typeface {
        static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .largeTitle) -> Font {
            .custom("Fraunces-SemiBold", size: size, relativeTo: style)
        }

        static func ui(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
            .custom(uiFace(weight), size: size, relativeTo: style)
        }

        private static func uiFace(_ weight: Font.Weight) -> String {
            if weight == Font.Weight.medium { return "HankenGrotesk-Medium" }
            if weight == Font.Weight.semibold { return "HankenGrotesk-SemiBold" }
            if weight == Font.Weight.bold || weight == Font.Weight.heavy || weight == Font.Weight.black {
                return "HankenGrotesk-Bold"
            }
            return "HankenGrotesk-Regular"
        }

        /// "Tech" voice for labels, units and captions: small, monospaced, slightly tracked. Latin only;
        /// never apply to joined scripts (see `ScriptFamily.allowsTracking`).
        static func mono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
            .system(size: size, weight: weight, design: .monospaced)
        }

        static func script(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
            .system(size: size, weight: weight, design: .default)
        }
    }

    /// Motion is quiet: a safety app, opened rarely, where a misread could hurt. No bounce, short moves,
    /// mostly fades. See Docs/MOTION.md.
    enum Motion {
        static let quick: Animation = .smooth(duration: 0.14)     // press, chip, tick
        static let themeSwap: Animation = .smooth(duration: 0.24)
        static let languageSwap: Animation = .smooth(duration: 0.24)
        static let reveal: Animation = .smooth(duration: 0.34)    // a card or screen arriving
        static let press: CGFloat = 0.96
    }

    /// Tactility. Use with `.sensoryFeedback(event.feedback, trigger: value)`.
    enum Haptic {
        case themeSwitch, languageSwap, exportComplete

        var feedback: SensoryFeedback {
            switch self {
            case .themeSwitch: .selection
            case .languageSwap: .impact(flexibility: .soft)
            case .exportComplete: .success
            }
        }
    }
}
