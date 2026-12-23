import SwiftUI
import EmergencyCore

/// Fold-to-fit print sheet: front on top, back below, fold line between, cut marks at the corners.
/// Everything is laid out in PDF points from real millimetres (85.6 x 53.98 mm per face).
struct CR80SheetView: View {
    let content: CardContent
    let payload: QRPayloadBuilder.Result
    let theme: CardThemeID
    var marginMM: Double = 10

    private var faceW: CGFloat { CGFloat(CR80.widthPoints) }
    private var faceH: CGFloat { CGFloat(CR80.heightPoints) }
    private var margin: CGFloat { CGFloat(CR80.points(fromMM: marginMM)) }
    private var radius: CGFloat { CGFloat(CR80.points(fromMM: CR80.cornerRadiusMM)) }

    var body: some View {
        let sheet = CR80.foldSheetPoints(marginMM: marginMM)
        ZStack(alignment: .topLeading) {
            Color.white
            Face(content: content, theme: theme, payload: nil)
                .frame(width: faceW, height: faceH)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .offset(x: margin, y: margin)
            // Upside down on the sheet, so it reads upright once folded behind the front.
            Face(content: content, theme: theme, payload: payload)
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

    /// Front (payload == nil): numbers, blood type, allergies, conditions. Back: meds, contact, QR, donor.
    private struct Face: View {
        let content: CardContent
        let theme: CardThemeID
        let payload: QRPayloadBuilder.Result?

        var body: some View {
            let c = theme.colors
            let primary = ScriptStyle(language: content.plan.primaryLanguage)
            ZStack(alignment: .topLeading) {
                c.background
                if payload == nil { front(c, primary) } else { back(c, primary) }
            }
            .environment(\.cardTheme, theme)
        }

        /// Every entry is printed: short lists one per line, long ones run together and shrink to fit.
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
                            Text(content.bloodHeader.primary).font(DesignTokens.Typeface.script(6.5, weight: .bold)).foregroundStyle(c.inkSecondary)
                            Text(BidiText.isolateLTR(blood)).font(DesignTokens.Typeface.display(36, relativeTo: .largeTitle)).foregroundStyle(c.accent)
                        }
                    }
                    if !allergies.isEmpty {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(content.allergyHeader.primary).font(DesignTokens.Typeface.script(7.5, weight: .bold)).foregroundStyle(c.alert)
                            Text(list(allergies.map(\.primary)))
                                .font(DesignTokens.Typeface.script(allergies.count <= 4 ? 13 : 11, weight: .bold))
                                .foregroundStyle(c.ink).lineLimit(5).minimumScaleFactor(0.5)
                            if let caption = captions.isEmpty ? content.allergyHeader.secondary : captions.joined(separator: " · ") {
                                Text(caption).font(DesignTokens.Typeface.ui(6, weight: .medium)).foregroundStyle(c.inkSecondary)
                                    .lineLimit(2).minimumScaleFactor(0.7)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if !content.conditions.isEmpty {
                    Text(content.conditions.map { item in
                            ([item.primary] + [item.secondary].compactMap { $0 }).joined(separator: " / ")
                        }.joined(separator: "  ·  "))
                        .font(DesignTokens.Typeface.script(8, weight: .bold)).foregroundStyle(c.ink)
                        .lineLimit(3).minimumScaleFactor(0.6)
                }
            }
            .environment(\.layoutDirection, primary.layoutDirection)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }

        private func back(_ c: ThemeColors, _ primary: ScriptStyle) -> some View {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    if !content.medications.isEmpty {
                        Text(content.medicationHeader.primary).font(DesignTokens.Typeface.script(6.5, weight: .bold)).foregroundStyle(c.inkSecondary)
                        Text(list(content.medications))
                            .font(DesignTokens.Typeface.ui(7.5, weight: .semibold)).foregroundStyle(c.ink)
                            .lineLimit(5).minimumScaleFactor(0.5)
                    }
                    if let phone = content.contactPhone {
                        Text(content.contactHeader.primary).font(DesignTokens.Typeface.script(6.5, weight: .bold)).foregroundStyle(c.inkSecondary)
                        Text(BidiText.isolateLTR([content.contactName, phone].compactMap { $0 }.joined(separator: " · ")))
                            .font(DesignTokens.Typeface.ui(9, weight: .semibold)).foregroundStyle(c.ink).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    if let notes = content.notes {
                        Text(notes.primary).font(DesignTokens.Typeface.script(6.5, weight: .medium)).foregroundStyle(c.ink)
                            .lineLimit(2).minimumScaleFactor(0.7)
                    }
                    if let donor = content.donor {
                        Text(donor.primary).font(DesignTokens.Typeface.script(7, weight: .medium)).foregroundStyle(c.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let payload, let img = QRImage.make(text: payload.text, pixelSide: 600) {
                    VStack(spacing: 2) {
                        Image(uiImage: img).interpolation(.none).resizable().frame(width: 66, height: 66)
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
