import Foundation

/// sRGB colours as 0xRRGGBB so palettes (and their contrast) are testable without SwiftUI.
public struct PaletteSpec: Sendable, Equatable {
    public let background: UInt32
    public let surface: UInt32
    public let ink: UInt32
    public let inkSecondary: UInt32
    public let accent: UInt32
    public let alert: UInt32
    public let hairline: UInt32
}

public enum CardThemeID: String, CaseIterable, Codable, Sendable, Identifiable {
    case paperWhite, oledObsidian, midnightPine, paramedicHighContrast

    public var id: String { rawValue }

    public var englishName: String {
        switch self {
        case .paperWhite: "White"
        case .oledObsidian: "Black"
        case .midnightPine: "Pine"
        case .paramedicHighContrast: "High Contrast"
        }
    }

    /// Light backgrounds need dark system furniture (clock, buttons) to stay visible in previews.
    public var isLight: Bool { ContrastMath.relativeLuminance(palette.background) > 0.4 }

    public var palette: PaletteSpec {
        switch self {
        case .paperWhite:
            PaletteSpec(background: 0xFFFFFF, surface: 0xF4F4F6, ink: 0x111113, inkSecondary: 0x57575C,
                        accent: 0xC4472A, alert: 0xB3261E, hairline: 0xE2E2E7)
        case .oledObsidian:
            PaletteSpec(background: 0x000000, surface: 0x121214, ink: 0xF5F5F7, inkSecondary: 0xAEAEB2,
                        accent: 0xE9A23B, alert: 0xFF5A4F, hairline: 0x2C2C2E)
        case .midnightPine:
            PaletteSpec(background: 0x0E2822, surface: 0x15352E, ink: 0xEDF2EA, inkSecondary: 0xA9BDB3,
                        accent: 0xE7B65A, alert: 0xFF8A75, hairline: 0x24463D)
        case .paramedicHighContrast:
            PaletteSpec(background: 0xFFD60A, surface: 0xFFFFFF, ink: 0x000000, inkSecondary: 0x1A1A1A,
                        accent: 0x000000, alert: 0xB00000, hairline: 0x000000)
        }
    }
}

/// WCAG 2.x relative luminance and contrast ratio.
public enum ContrastMath {
    public static func relativeLuminance(_ hex: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let c = Double((hex >> shift) & 0xFF) / 255.0
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }

    public static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let la = relativeLuminance(a), lb = relativeLuminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
}
