import SwiftUI
import EmergencyCore

/// The wallpaper itself: what a stranger reads on the locked phone. Logical size = profile size, so
/// `ImageRenderer` at the profile's pixel scale produces a native-resolution PNG.
/// Contains NO system UI; `SystemUIOverlay` is drawn on top in the simulator only and is never exported.
struct LockScreenCanvasView: View {
    let content: CardContent
    let theme: CardThemeID
    let zone: SafeZone
    var face: CardFace = .standard
    var showsDraftMarkers = false
    var onPlan: (@MainActor @Sendable (LayoutPlan) -> Void)?

    var body: some View {
        let colors = theme.colors
        let primary = ScriptStyle(language: content.plan.primaryLanguage)
        let secondary = content.plan.secondaryLanguage.map(ScriptStyle.init(language:))

        ZStack(alignment: .topLeading) {
            colors.background
            PlannedStack(gap: DesignTokens.Space.x2, onPlan: onPlan) {
                if !content.numbers.isEmpty {
                    NumbersBlock(chips: content.numbers, primary: primary, secondary: secondary)
                        .cardBlock(.numbers)
                }
                if !content.allergies.isEmpty {
                    VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                        SectionLabel(text: content.allergyHeader, primary: primary, secondary: secondary, tone: .alert)
                        ForEach(Array(content.allergies.enumerated()), id: \.offset) { _, item in
                            BilingualLine(text: item, primary: primary, secondary: secondary, size: 40,
                                          showsDraftMarker: showsDraftMarkers)
                        }
                    }
                    .cardBlock(.allergies)
                }
                if let blood = content.bloodType {
                    // The face sits beside the blood type, so it costs no extra height in the safe zone.
                    HStack(alignment: .center, spacing: DesignTokens.Space.x2) {
                        VStack(alignment: .leading, spacing: 0) {
                            SectionLabel(text: content.bloodHeader, primary: primary, secondary: secondary)
                            Text(BidiText.isolateLTR(blood))
                                .font(DesignTokens.Typeface.display(60, relativeTo: .largeTitle))
                                .foregroundStyle(colors.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        FaceBadge(face: face)
                    }
                    .cardBlock(.bloodType)
                }
                if !content.conditions.isEmpty {
                    VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                        SectionLabel(text: content.conditionHeader, primary: primary, secondary: secondary)
                        ForEach(Array(content.conditions.enumerated()), id: \.offset) { _, item in
                            BilingualLine(text: item, primary: primary, secondary: secondary, size: 24,
                                          captionSize: 13, showsDraftMarker: showsDraftMarkers)
                        }
                    }
                    .cardBlock(.conditions)
                }
                if !content.medications.isEmpty {
                    VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                        SectionLabel(text: content.medicationHeader, primary: primary, secondary: secondary)
                        ForEach(content.medications, id: \.self) { med in
                            Text(med)
                                .font(DesignTokens.Typeface.ui(15, weight: .semibold))
                                .foregroundStyle(colors.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .cardBlock(.medications)
                }
                if let phone = content.contactPhone {
                    HStack(alignment: .bottom, spacing: DesignTokens.Space.x2) {
                    VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                        SectionLabel(text: content.contactHeader, primary: primary, secondary: secondary)
                        Text(BidiText.isolateLTR([content.contactName, phone].compactMap { $0 }.joined(separator: "  ·  ")))
                            .font(DesignTokens.Typeface.ui(21, weight: .semibold))
                            .foregroundStyle(colors.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    // Fallback spot when there is no blood type to sit beside.
                    if content.bloodType == nil { FaceBadge(face: face) }
                    }
                    .cardBlock(.contact)
                }
                if let donor = content.donor {
                    SectionLabel(text: donor, primary: primary, secondary: secondary)
                        .cardBlock(.donor)
                }
            }
            .environment(\.layoutDirection, primary.layoutDirection)
            .frame(width: zone.content.width, height: zone.content.height, alignment: .topLeading)
            .clipped()
            .offset(x: zone.content.x, y: zone.content.y)
        }
        .frame(width: zone.profile.width, height: zone.profile.height, alignment: .topLeading)
        .environment(\.cardTheme, theme)
    }
}
