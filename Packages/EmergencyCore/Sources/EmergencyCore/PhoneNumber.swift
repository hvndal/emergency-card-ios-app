import Foundation

/// Owner-typed phone numbers, prepared for dialling and speaking.
public enum PhoneNumber {
    /// ASCII digits and "+". A "(0)" after an international code is dropped: that trunk prefix only works
    /// inside the country, so "+44 (0)7700 900123" dials as +447700900123.
    public static func dialable(_ phone: String) -> String {
        // Numbers pasted from other apps often arrive wrapped in invisible direction marks.
        var text = String(String.UnicodeScalarView(phone.unicodeScalars.filter { $0.properties.generalCategory != .format }))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("+") {
            text = text.replacingOccurrences(of: #"\(\s*0\s*\)"#, with: "", options: .regularExpression)
        }
        return String(text.compactMap { character -> Character? in
            if character == "+" { return "+" }
            guard character.isNumber, let value = character.wholeNumberValue, value < 10 else { return nil }
            return Character(String(value))
        })
    }
}
