import SwiftUI
import EmergencyCore

/// Live preview with the safe-zone simulator. Theme and picture choices are saved on the card.
struct LockScreenSimulatorView: View {
    let input: CardInput
    /// What the QR card would hold, so the warnings only promise what it really carries.
    let code: QRPayloadBuilder.Result?
    @Binding var theme: CardThemeID
    @Binding var face: CardFace

    @State private var chosenDevice: LockScreenProfile?
    // Saved, because the exported picture follows them.
    @AppStorage(LockScreenChoices.clock) private var clock: ClockStyle = .standard
    @AppStorage(LockScreenChoices.notifications) private var notifications = 2
    @AppStorage(LockScreenChoices.widgetRow) private var widgetRow = false
    @State private var showSystemUI = true
    @State private var showZones = false
    @State private var dimmed = false
    @State private var plan: LayoutPlan?
    @State private var fullScreen = false

    private static let glossary = try? GlossaryStore.bundled()
    private static let directory = try? EmergencyNumberDirectory.bundled()

    private var content: CardContent? {
        guard let glossary = Self.glossary else { return nil }
        return CardContentBuilder.make(input, glossary: glossary, directory: Self.directory)
    }

    private var profile: LockScreenProfile { chosenDevice ?? .thisDevice }

    private var zone: SafeZone {
        SafeZone.make(profile: profile, clock: clock,
                      notifications: LockScreenChoices.effectiveNotifications(notifications), widgetRow: widgetRow)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Space.x3) {
                preview
                warnings
                controls
            }
            .padding(DesignTokens.Grid.margin)
        }
        .navigationTitle("Lock screen preview")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notifications = LockScreenChoices.effectiveNotifications(notifications) }
        .sensoryFeedback(DesignTokens.Haptic.themeSwitch.feedback, trigger: theme)
        .sensoryFeedback(.selection, trigger: clock)
        .sensoryFeedback(.selection, trigger: notifications)
        .animation(DesignTokens.Motion.themeSwap, value: theme)
        .fullScreenCover(isPresented: $fullScreen) {
            if let content {
                LockScreenFullScreenView(content: content, theme: theme, face: face, clock: clock,
                                         notifications: notifications, widgetRow: widgetRow,
                                         showSystemUI: showSystemUI, dimmed: dimmed)
            }
        }
    }

    private var preview: some View {
        GeometryReader { geo in
            let scale = min(1, geo.size.width / profile.width)
            ZStack(alignment: .topLeading) {
                if let content {
                    LockScreenCanvasView(content: content, theme: theme, zone: zone, face: face, showsDraftMarkers: true) { newPlan in
                        if plan != newPlan { plan = newPlan }
                    }
                    if showSystemUI || showZones || dimmed {
                        SystemUIOverlay(zone: zone, showsFurniture: showSystemUI, showsZoneTints: showZones,
                                        dimmed: dimmed, onLightBackground: theme.isLight)
                    }
                }
            }
            .frame(width: profile.width, height: profile.height)
            .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: profile.width * scale, height: profile.height * scale, alignment: .topLeading)
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(profile.aspectRatio, contentMode: .fit)
    }

    @ViewBuilder
    private var warnings: some View {
        if let plan {
            VStack(alignment: .leading, spacing: DesignTokens.Space.x1) {
                if plan.overflows {
                    Label { Text(LockScreenChoices.overflowMessage(notifications: notifications)) } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .foregroundStyle(.red)
                } else if let code {
                    let lines = plan.leftOffMessages(code: code)
                    ForEach(lines.indices, id: \.self) { index in
                        Label { Text(lines[index]) } icon: { Image(systemName: "info.circle") }
                            .foregroundStyle(.secondary)
                    }
                }
                if content?.usesDraftText == true {
                    Label("Some wording is an unreviewed draft translation and is marked on the preview.",
                          systemImage: "character.book.closed")
                        .foregroundStyle(.secondary)
                }
            }
            .font(DesignTokens.Typeface.ui(13, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.x2) {
            Button { fullScreen = true } label: {
                Label("Full screen", systemImage: "arrow.up.left.and.arrow.down.right").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("fullscreen")

            Picker("Clock", selection: $clock) {
                Text("Standard clock").tag(ClockStyle.standard)
                Text("Compact clock").tag(ClockStyle.compact)
            }
            .pickerStyle(.segmented)

            Stepper("Notifications: \(notifications)", value: $notifications, in: LockScreenChoices.notificationRange)
            Toggle("Widget row", isOn: $widgetRow)
            Toggle("Show lock-screen UI", isOn: $showSystemUI)
            Toggle("Show safe zones", isOn: $showZones)
            Toggle("Always-On dim", isOn: $dimmed)

            Picker("Face", selection: $face) {
                Text("Adult").tag(CardFace.adult)
                Text("Child").tag(CardFace.kid)
                Text("No picture").tag(CardFace.none)
            }
            .pickerStyle(.segmented)

            Picker("Device", selection: Binding(get: { profile }, set: { chosenDevice = $0 })) {
                Text("This iPhone").tag(LockScreenProfile.thisDevice)
                ForEach(LockScreenProfile.all) { Text(verbatim: $0.name).tag($0) }
            }

            HStack(spacing: DesignTokens.Space.x1) {
                ForEach(CardThemeID.allCases) { t in
                    Button { theme = t } label: { ThemeSwatch(theme: t, isSelected: t == theme) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("theme-\(t.rawValue)")
                }
            }
        }
        .font(DesignTokens.Typeface.ui(15))
    }
}

struct ThemeSwatch: View {
    let theme: CardThemeID
    let isSelected: Bool

    var body: some View {
        let c = theme.colors
        RoundedRectangle(cornerRadius: DesignTokens.Radius.control)
            .fill(c.background)
            .overlay(Text(verbatim: "Aa").font(DesignTokens.Typeface.display(20)).foregroundStyle(c.accent))
            .overlay(RoundedRectangle(cornerRadius: DesignTokens.Radius.control)
                .stroke(isSelected ? c.accent : c.hairline, lineWidth: isSelected ? 2 : 1))
            .frame(height: 56)
            .accessibilityLabel(Text(theme.displayName))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The card exactly as it will sit on this iPhone's lock screen. Tap anywhere to go back.
struct LockScreenFullScreenView: View {
    @Environment(\.dismiss) private var dismiss
    let content: CardContent
    let theme: CardThemeID
    let face: CardFace
    let clock: ClockStyle
    let notifications: Int
    let widgetRow: Bool
    let showSystemUI: Bool
    let dimmed: Bool

    var body: some View {
        GeometryReader { geo in
            let device = LockScreenProfile(id: "this", name: "This iPhone", width: geo.size.width, height: geo.size.height)
            let zone = SafeZone.make(profile: device, clock: clock,
                                     notifications: LockScreenChoices.effectiveNotifications(notifications),
                                     widgetRow: widgetRow)
            ZStack(alignment: .topLeading) {
                LockScreenCanvasView(content: content, theme: theme, zone: zone, face: face, showsDraftMarkers: true)
                if showSystemUI {
                    SystemUIOverlay(zone: zone, dimmed: dimmed, onLightBackground: theme.isLight)
                }
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your card")
        .accessibilityValue(Text(verbatim: content.accessibilitySummary))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { dismiss() }
        .accessibilityAction(.escape) { dismiss() }
        .accessibilityIdentifier("fullscreen-view")
    }
}
