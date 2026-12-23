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
    var recorder: PlanRecorder?
    var onPlan: (@MainActor @Sendable (LayoutPlan) -> Void)?

    var body: some View {
        let colors = theme.colors
        let primary = ScriptStyle(language: content.plan.primaryLanguage)
        let secondary = content.plan.secondaryLanguage.map(ScriptStyle.init(language:))

        ZStack(alignment: .topLeading) {
            colors.background
            // Up to two steps smaller to keep conditions and the contact; if that isn't enough, the largest
            // size the vital blocks allow. The planner then drops what still doesn't fit.
            ViewThatFits(in: .vertical) {
                blocks(1, primary, secondary, keeping: .important)
                blocks(0.86, primary, secondary, keeping: .important)
                blocks(0.72, primary, secondary, keeping: .important)
                blocks(1, primary, secondary, keeping: .critical)
                blocks(0.86, primary, secondary, keeping: .critical)
                blocks(0.72, primary, secondary, keeping: .critical)
            }
            .environment(\.layoutDirection, primary.layoutDirection)
            .frame(width: zone.content.width, height: zone.content.height, alignment: .topLeading)
            .clipped()
            .offset(x: zone.content.x, y: zone.content.y)
        }
        .frame(width: zone.profile.width, height: zone.profile.height, alignment: .topLeading)
        .environment(\.cardTheme, theme)
        // The card is a picture: the owner's text-size setting must not change what gets saved.
        .dynamicTypeSize(.large)
    }

    private func blocks(_ s: CGFloat, _ primary: ScriptStyle, _ secondary: ScriptStyle?,
                        keeping: BlockTier) -> some View {
        let colors = theme.colors
        return PlannedStack(gap: DesignTokens.Space.x2 * s, mustKeep: keeping, recorder: recorder, onPlan: onPlan) {
            if !content.numbers.isEmpty {
                NumbersBlock(chips: content.numbers, primary: primary, secondary: secondary, scale: s)
                    .cardBlock(.numbers)
            }
            if !content.allergies.isEmpty {
                VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                    SectionLabel(text: content.allergyHeader, primary: primary, secondary: secondary, tone: .alert)
                    ForEach(Array(content.allergies.enumerated()), id: \.offset) { _, item in
                        BilingualLine(text: item, primary: primary, secondary: secondary, size: 40 * s,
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
                            .font(DesignTokens.Typeface.display(60 * s, relativeTo: .largeTitle))
                            .foregroundStyle(colors.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    FaceBadge(face: face, size: 76 * s)
                }
                .cardBlock(.bloodType)
            }
            if !content.conditions.isEmpty {
                VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                    SectionLabel(text: content.conditionHeader, primary: primary, secondary: secondary)
                    ForEach(Array(content.conditions.enumerated()), id: \.offset) { _, item in
                        BilingualLine(text: item, primary: primary, secondary: secondary, size: 24 * s,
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
                            .font(DesignTokens.Typeface.ui(max(12, 15 * s), weight: .semibold))
                            .foregroundStyle(colors.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .cardBlock(.medications)
            }
            if content.contactName != nil || content.contactPhone != nil {
                HStack(alignment: .bottom, spacing: DesignTokens.Space.x2) {
                    VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                        SectionLabel(text: content.contactHeader, primary: primary, secondary: secondary)
                        ContactLine(name: content.contactName, phone: content.contactPhone)
                            .font(DesignTokens.Typeface.ui(21 * s, weight: .semibold))
                            .foregroundStyle(colors.ink)
                    }
                    // Fallback spot when there is no blood type to sit beside.
                    if content.bloodType == nil { FaceBadge(face: face, size: 76 * s) }
                }
                .cardBlock(.contact)
            }
            if let notes = content.notes {
                VStack(alignment: .leading, spacing: DesignTokens.Space.half) {
                    SectionLabel(text: content.notesHeader, primary: primary, secondary: secondary)
                    Text(notes.primary)
                        .font(DesignTokens.Typeface.script(max(12, 15 * s), weight: .medium))
                        .foregroundStyle(colors.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let original = notes.secondary {
                        Text(original)
                            .font(DesignTokens.Typeface.ui(12, weight: .medium))
                            .foregroundStyle(colors.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let marker = content.notesTranslationMarker {
                        Text(marker)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(colors.inkSecondary)
                    }
                }
                .cardBlock(.notes)
            }
            if let donor = content.donor {
                SectionLabel(text: donor, primary: primary, secondary: secondary)
                    .cardBlock(.donor)
            }
        }
    }
}
