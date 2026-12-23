import SwiftUI
import EmergencyCore

/// Fold-to-fit print sheet: front on top, back below, fold line between, cut marks at the corners.
/// Everything is laid out in PDF points from real millimetres (85.6 x 53.98 mm per face).
struct CR80SheetView: View {
    let content: CardContent
    /// The QR picture for the back; nil when the details don't fit in one.
    let code: UIImage?
    let theme: CardThemeID
    /// Type size step, chosen by the exporter so that nothing is cut off either face.
    var scale: CGFloat = 1
    var marginMM: Double = 10

    private var faceW: CGFloat { CGFloat(CR80.widthPoints) }
    private var faceH: CGFloat { CGFloat(CR80.heightPoints) }
    private var margin: CGFloat { CGFloat(CR80.points(fromMM: marginMM)) }
    private var radius: CGFloat { CGFloat(CR80.points(fromMM: CR80.cornerRadiusMM)) }

    var body: some View {
        let sheet = CR80.foldSheetPoints(marginMM: marginMM)
        ZStack(alignment: .topLeading) {
            Color.white
            Face(content: content, theme: theme, isBack: false, code: nil, scale: scale)
                .frame(width: faceW, height: faceH)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .offset(x: margin, y: margin)
            // Upside down on the sheet, so it reads upright once folded behind the front.
            Face(content: content, theme: theme, isBack: true, code: code, scale: scale)
                .frame(width: faceW, height: faceH)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .rotationEffect(.degrees(180))
                .offset(x: margin, y: margin + faceH)
            Path { p in
                p.move(to: CGPoint(x: margin - 12, y: margin + faceH))
                p.addLine(to: CGPoint(x: margin + faceW + 12, y: margin + faceH))
            }
            .stroke(Color.gray, style: StrokeStyle(lineWidth: 0.5, dash: [4, 3]))
            Text("fold").font(.system(size: 6)).foregroundStyle(.gray)
                .offset(x: margin + faceW + 14, y: margin + faceH - 4)
            CutMarks(left: margin, top: margin, width: faceW, height: faceH * 2)
        }
        .frame(width: CGFloat(sheet.width), height: CGFloat(sheet.height), alignment: .topLeading)
        .dynamicTypeSize(.large)     // printed size is fixed, whatever the owner's text-size setting
    }

    private struct CutMarks: View {
        let left: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat
        var body: some View {
            Path { p in
                for (x, y) in [(left, top), (left + width, top), (left, top + height), (left + width, top + height)] {
                    let sx: CGFloat = x == left ? -1 : 1, sy: CGFloat = y == top ? -1 : 1
                    p.move(to: CGPoint(x: x + sx * 4, y: y)); p.addLine(to: CGPoint(x: x + sx * 12, y: y))
                    p.move(to: CGPoint(x: x, y: y + sy * 4)); p.addLine(to: CGPoint(x: x, y: y + sy * 12))
                }
            }
            .stroke(Color.black, lineWidth: 0.4)
        }
    }

    /// Front: numbers, blood type, allergies, conditions. Back: meds, contact, notes, donor and the QR code.
    /// Nothing has a line limit: the exporter measures each face and picks a type size at which all of it fits.
    struct Face: View {
        let content: CardContent
        let theme: CardThemeID
        let isBack: Bool
        let code: UIImage?
        let scale: CGFloat

        var body: some View {
            let c = theme.colors
            let primary = ScriptStyle(language: content.plan.primaryLanguage)
            ZStack(alignment: .topLeading) {
                c.background
                if isBack { back(c, primary) } else { front(c, primary) }
            }
            .environment(\.cardTheme, theme)
        }

        private func size(_ points: CGFloat) -> CGFloat { max(5.5, points * scale) }

        /// Short lists one per line, long ones run together.
        private func list(_ items: [String]) -> String {
            items.joined(separator: items.count <= 4 ? "\n" : " · ")
        }

        private func front(_ c: ThemeColors, _ primary: ScriptStyle) -> some View {
            let allergies = content.allergies
            let captions = allergies.compactMap(\.secondary)
            let uiScript = ScriptFamily.resolve(Bundle.main.preferredLocalizations.first ?? "en")
            return VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("EMERGENCY CARD").font(DesignTokens.Typeface.display(8, relativeTo: .caption))
                        .tracking(uiScript.allowsTracking ? 1 : 0).foregroundStyle(c.ink)
                    Spacer()
                    ForEach(content.numbers) { chip in
                        Text(verbatim: "\(BidiText.isolateLTR(chip.number)) \(chip.label.primary)")
                            .font(DesignTokens.Typeface.script(7.5, weight: .bold)).foregroundStyle(c.accent)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                HStack(alignment: .top, spacing: 10) {
                    if let blood = content.bloodType {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(content.bloodHeader.primary).font(DesignTokens.Typeface.script(size(6.5), weight: .bold)).foregroundStyle(c.inkSecondary)
                            Text(BidiText.isolateLTR(blood)).font(DesignTokens.Typeface.display(36 * scale, relativeTo: .largeTitle)).foregroundStyle(c.accent)
                        }
                    }
                    if !allergies.isEmpty {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(content.allergyHeader.primary).font(DesignTokens.Typeface.script(size(7.5), weight: .bold)).foregroundStyle(c.alert)
                            Text(list(allergies.map(\.primary)))
                                .font(DesignTokens.Typeface.script(size(allergies.count <= 4 ? 13 : 11), weight: .bold))
                                .foregroundStyle(c.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            if let caption = captions.isEmpty ? content.allergyHeader.secondary : captions.joined(separator: " · ") {
                                Text(caption).font(DesignTokens.Typeface.ui(size(6), weight: .medium)).foregroundStyle(c.inkSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if !content.conditions.isEmpty {
                    Text(content.conditions.map { item in
                            ([item.primary] + [item.secondary].compactMap { $0 }).joined(separator: " / ")
                        }.joined(separator: "  ·  "))
                        .font(DesignTokens.Typeface.script(size(8), weight: .bold)).foregroundStyle(c.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .environment(\.layoutDirection, primary.layoutDirection)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }

        private func back(_ c: ThemeColors, _ primary: ScriptStyle) -> some View {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    if !content.medications.isEmpty {
                        Text(content.medicationHeader.primary).font(DesignTokens.Typeface.script(size(6.5), weight: .bold)).foregroundStyle(c.inkSecondary)
                        Text(list(content.medications))
                            .font(DesignTokens.Typeface.ui(size(7.5), weight: .semibold)).foregroundStyle(c.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if content.contactName != nil || content.contactPhone != nil {
                        Text(content.contactHeader.primary).font(DesignTokens.Typeface.script(size(6.5), weight: .bold)).foregroundStyle(c.inkSecondary)
                        if let name = content.contactName {
                            Text(verbatim: BidiText.isolateAuto(name))
                                .font(DesignTokens.Typeface.ui(size(8), weight: .semibold)).foregroundStyle(c.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        // Its own line, isolated: never cut off, never reordered by a right-to-left name.
                        if let phone = content.contactPhone {
                            Text(verbatim: BidiText.isolateLTR(phone))
                                .font(DesignTokens.Typeface.ui(size(9), weight: .semibold)).foregroundStyle(c.ink)
                                .fixedSize(horizontal: false, vertical: true)   // wraps and is measured
                        }
                    }
                    if let notes = content.notes {
                        Text(notes.primary).font(DesignTokens.Typeface.script(size(6.5), weight: .medium)).foregroundStyle(c.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if let original = notes.secondary {
                            Text(original).font(DesignTokens.Typeface.ui(size(6), weight: .medium)).foregroundStyle(c.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if let marker = content.notesTranslationMarker {
                            Text(marker).font(.system(size: 5.5, weight: .bold, design: .monospaced)).foregroundStyle(c.inkSecondary)
                        }
                    }
                    if let donor = content.donor {
                        Text(donor.primary).font(DesignTokens.Typeface.script(size(7), weight: .medium)).foregroundStyle(c.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let code {
                    VStack(spacing: 2) {
                        Image(uiImage: code).interpolation(.none).resizable().frame(width: 66, height: 66)
                            .padding(3).background(Color.white)
                        Text("Scan: works offline").font(DesignTokens.Typeface.ui(5.5, weight: .medium)).foregroundStyle(c.inkSecondary)
                    }
                }
            }
            .environment(\.layoutDirection, primary.layoutDirection)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
