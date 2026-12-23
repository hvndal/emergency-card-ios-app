import Foundation

public enum ScriptFamily: String, Sendable, CaseIterable {
    case latin, cyrillic, greek, hebrew, arabic, devanagari, bengali, thai
    case cjkJapanese, cjkKorean, cjkSimplified, cjkTraditional

    /// Resolve a BCP-47-ish code ("ja", "zh-Hant", "zh-TW", "ar-EG", "en_GB").
    public static func resolve(_ code: String) -> ScriptFamily {
        let parts = code.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-").map(String.init)
        guard let lang = parts.first else { return .latin }
        switch lang {
        case "ja": return .cjkJapanese
        case "ko": return .cjkKorean
        case "zh":
            let rest = Set(parts.dropFirst())
            if rest.contains("hant") || rest.contains("tw") || rest.contains("hk") || rest.contains("mo") { return .cjkTraditional }
            return .cjkSimplified
        case "ar", "fa", "ur", "ps", "ckb", "ug": return .arabic
        case "he", "yi": return .hebrew
        case "hi", "mr", "ne", "sa": return .devanagari
        case "bn", "as": return .bengali
        case "th": return .thai
        case "ru", "uk", "bg", "sr", "be", "mk", "kk": return .cyrillic
        case "el": return .greek
        default: return .latin
        }
    }

    /// Line-height multiplier that keeps marks and stacked diacritics from clipping.
    public var lineHeightMultiplier: Double {
        switch self {
        case .latin, .cyrillic, .greek, .hebrew: 1.2
        case .cjkJapanese, .cjkKorean, .cjkSimplified, .cjkTraditional: 1.28
        case .arabic, .devanagari, .bengali, .thai: 1.5
        }
    }

    /// Letter-spacing (tracking) breaks joining in cursive scripts and abugidas. Never apply it there.
    public var allowsTracking: Bool {
        switch self {
        case .arabic, .devanagari, .bengali, .thai: false
        default: true
        }
    }

    /// Italic and synthetic bold are not part of these scripts' typography.
    public var allowsItalic: Bool {
        switch self {
        case .latin, .cyrillic, .greek: true
        default: false
        }
    }
}

public enum TextDirection: String, Sendable { case leftToRight, rightToLeft }

public enum LanguageDirection {
    /// Languages written right-to-left that the card may be exported in. Superset of the glossary's `rtl` list.
    public static let rtlLanguages: Set<String> = ["ar", "he", "fa", "ur", "ps", "ckb", "ug", "yi"]

    public static func direction(of code: String) -> TextDirection {
        let lang = code.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-").first.map(String.init) ?? ""
        return rtlLanguages.contains(lang) ? .rightToLeft : .leftToRight
    }
}

/// Unicode bidi isolates keep digits, phone numbers and Latin drug names in a stable order
/// inside right-to-left runs (so "+44 7700 900123" never gets visually reordered).
public enum BidiText {
    public static let lri = "\u{2066}", rli = "\u{2067}", fsi = "\u{2068}", pdi = "\u{2069}"

    public static func isolateLTR(_ s: String) -> String { lri + s + pdi }
    public static func isolateAuto(_ s: String) -> String { fsi + s + pdi }
}

/// Which language is large (the destination, read by a stranger) and which is the small caption
/// (the owner's own language). Same language => single-language card.
public struct DualScriptPlan: Sendable, Equatable {
    public let primaryLanguage: String
    public let secondaryLanguage: String?
    public let primaryScript: ScriptFamily
    public let secondaryScript: ScriptFamily?
    public let primaryDirection: TextDirection
    public let secondaryDirection: TextDirection?

    public init(destination: String, home: String) {
        let d = Self.base(destination), h = Self.base(home)
        primaryLanguage = destination
        primaryScript = .resolve(destination)
        primaryDirection = LanguageDirection.direction(of: destination)
        if d == h {
            secondaryLanguage = nil; secondaryScript = nil; secondaryDirection = nil
        } else {
            secondaryLanguage = home
            secondaryScript = .resolve(home)
            secondaryDirection = LanguageDirection.direction(of: home)
        }
    }

    public var isDual: Bool { secondaryLanguage != nil }
    /// When the two languages run in opposite directions each block carries its own direction.
    public var mixedDirection: Bool { isDual && primaryDirection != secondaryDirection }

    private static func base(_ code: String) -> String {
        code.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-").first.map(String.init) ?? code
    }
}
