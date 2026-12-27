import SwiftUI
import SwiftData
import EmergencyCore

struct RootView: View {
    @AppStorage("onboarding.seen") private var seenOnboarding = false
    @State private var makeFirstCard = false

    var body: some View {
        Group {
            if seenOnboarding {
                HomeView(makeFirstCard: $makeFirstCard)
            } else {
                OnboardingView { wantsCard in
                    makeFirstCard = wantsCard
                    withAnimation(DesignTokens.Motion.reveal) { seenOnboarding = true }
                }
                .transition(.opacity)
            }
        }
        .tint(.brandText)
    }
}

/// The card is the home screen: see it, change it, save it.
struct HomeView: View {
    /// Set by the introduction's "Make my card".
    @Binding var makeFirstCard: Bool
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Profile.sortIndex) private var profiles: [Profile]
    @AppStorage("profiles.activeID") private var activeID = ""
    @AppStorage(ReminderScheduler.enabledKey) private var remindersOn = false
    @AppStorage(WidgetSync.profileKey) private var widgetsProfileID = ""
    @AppStorage(LockScreenChoices.clock) private var clock: ClockStyle = .standard
    @AppStorage(LockScreenChoices.notifications) private var notifications = 2
    @AppStorage(LockScreenChoices.widgetRow) private var widgetRow = false
    @State private var editing: Profile?
    @State private var settingUp: Profile?
    @State private var deleting: Profile?
    @State private var ring = 0
    @State private var speaker = CardSpeaker()
    @State private var speechMessage: LocalizedStringResource?
    /// True when the card shown can't hold its allergies, blood type and numbers.
    @State private var overflowing = false
    @State private var flipped = false
    @State private var saves = 0

    private static let glossary = try? GlossaryStore.bundled()
    private static let directory = try? EmergencyNumberDirectory.bundled()

    private var active: Profile? { profiles.first { $0.id.uuidString == activeID } ?? profiles.first }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                if let profile = active {
                    card(profile)
                } else {
                    empty
                }
            }
            .navigationTitle("Emergency Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let profile = active {
                    ToolbarItem(placement: .topBarLeading) { people(profile) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape") }
                        .accessibilityIdentifier("settings")
                }
            }
        }
        // Opening "my card" from Siri or the Control pops whatever screen is showing.
        .id(CardRouter.shared.requests)
        // Outside `.id`, so an open editor isn't torn down with typed text in it: it saves and closes itself.
        .sheet(item: $editing, onDismiss: { saved() }) { ProfileEditorView(profile: $0) }
        .sheet(item: $settingUp, onDismiss: { saved() }) { SetupView(profile: $0) }
        .confirmationDialog("Delete this card?", isPresented: Binding(get: { deleting != nil },
                                                                      set: { if !$0 { deleting = nil } })) {
            Button("Delete", role: .destructive) { delete() }
        } message: {
            if let deleting, let next = shownAfterDeleting(deleting) {
                Text("Its details are removed from this iPhone, and widgets and Apple Watch will show \(next.displayName) instead. This can't be undone.")
            } else {
                Text("Its details are removed from this iPhone. This can't be undone.")
            }
        }
        .onChange(of: CardRouter.shared.requests) { deleting = nil; flipped = false }
        .onChange(of: activeID) { flipped = false }
        .sensoryFeedback(.selection, trigger: activeID)
        .sensoryFeedback(.success, trigger: saves)
        .sensoryFeedback(.impact(weight: .light), trigger: speaker.isSpeaking)
        .onChange(of: scenePhase) { _, phase in if phase != .active { speaker.stop() } }
        .task {
            WidgetSync.update(context)
            if makeFirstCard {
                makeFirstCard = false
                if profiles.isEmpty { add(name: String(localized: "Me")) }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: DesignTokens.Space.x3) {
            BoilingArt(name: "ArtCard").frame(maxHeight: 240).modifier(Ring(trigger: ring))
            Text("No card yet").font(DesignTokens.Typeface.display(30))
            Text("Two minutes: allergies, blood type and who to call.")
                .font(DesignTokens.Typeface.ui(16)).foregroundStyle(.secondary)
            Button("Make my card") { add(name: String(localized: "Me")) }
                .buttonStyle(SquishButtonStyle())
                .accessibilityIdentifier("make-card")
        }
        .multilineTextAlignment(.center)
        .padding(DesignTokens.Grid.margin)
        .onAppear { ring += 1 }
    }

    private func people(_ current: Profile) -> some View {
        Menu {
            Picker("Cards", selection: Binding(get: { current.id.uuidString }, set: { activeID = $0 })) {
                ForEach(profiles) { Text(verbatim: $0.displayName).tag($0.id.uuidString) }
            }
            Button("Add a person", systemImage: "person.badge.plus") { add(name: "") }
            if profiles.count > 1 {
                let isShown = WidgetSync.shownProfile(in: profiles, chosen: widgetsProfileID)?.id == current.id
                Button("Show on widgets and Watch", systemImage: isShown ? "checkmark" : "applewatch") {
                    widgetsProfileID = current.id.uuidString
                    WidgetSync.update(context)
                }
                .disabled(isShown)
                Button("Delete this card", systemImage: "trash", role: .destructive) { deleting = current }
            }
        } label: {
            // The name stays visible, so nobody edits or saves the wrong person's card.
            Label { Text(verbatim: current.displayName) } icon: { Image(systemName: "person.2") }
                .labelStyle(.titleAndIcon)
        }
    }

    @ViewBuilder
    private func card(_ profile: Profile) -> some View {
        if typeSize.isAccessibilitySize {
            // Large text doesn't fit one screen: scroll, with the picture at a fixed height.
            ScrollView { cardStack(profile, previewHeight: 460) }
        } else {
            cardStack(profile, previewHeight: nil)
        }
    }

    private func cardStack(_ profile: Profile, previewHeight: CGFloat?) -> some View {
        let row = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: DesignTokens.Space.x2))
            : AnyLayout(HStackLayout(spacing: DesignTokens.Space.x3))
        return VStack(spacing: DesignTokens.Space.x2) {
            if FreshnessPolicy.isDue(anchor: profile.freshnessAnchor, now: .now) { stillRight(profile) }
            if let glossary = Self.glossary {
                preview(CardContentBuilder.make(profile.cardInput, glossary: glossary, directory: Self.directory), profile)
                    .frame(height: previewHeight)
                if overflowing {
                    Label { Text(LockScreenChoices.overflowMessage(notifications: notifications)) } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.footnote)
                    .foregroundStyle(.red)
                }
            }
            row {
                NavigationLink {
                    LockScreenSimulatorView(input: profile.cardInput, code: code(for: profile),
                                            theme: Binding(get: { profile.theme }, set: { profile.theme = $0 }),
                                            face: Binding(get: { profile.face }, set: { profile.face = $0 }))
                } label: {
                    Label("Try it on a lock screen", systemImage: "iphone")
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("simulator")
                Button {
                    speaker.isSpeaking ? speaker.stop() : readAloud(profile)
                } label: {
                    Label(speaker.isSpeaking ? LocalizedStringKey("Stop") : LocalizedStringKey("Read aloud"),
                          systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .symbolEffect(.variableColor.iterative, isActive: speaker.isSpeaking)
            }
            .font(DesignTokens.Typeface.ui(15, weight: .semibold))
            if let speechMessage { Text(speechMessage).font(.footnote).foregroundStyle(.secondary) }
            row {
                Button("Edit") { editing = profile }
                    .buttonStyle(SquishButtonStyle(fill: .brandGreen))
                    .accessibilityIdentifier("edit")
                NavigationLink("Save it") { ExportView(profile: profile) }
                    .buttonStyle(SquishButtonStyle())
                    .accessibilityIdentifier("save")
            }
        }
        .padding(DesignTokens.Grid.margin)
    }

    private func preview(_ content: CardContent, _ profile: Profile) -> some View {
        GeometryReader { geo in
            let size = LockScreenProfile.thisDevice
            let scale = min(geo.size.width / size.width, geo.size.height / size.height)
            let card = CGSize(width: size.width * scale, height: size.height * scale)
            let plain = profile.theme == .oledObsidian || profile.theme == .paperWhite
            let corner = 44 * scale
            let edge = RoundedRectangle(cornerRadius: corner, style: .continuous)
            let zone = SafeZone.make(profile: size, clock: clock,
                                     notifications: LockScreenChoices.effectiveNotifications(notifications),
                                     widgetRow: widgetRow)
            LivingCard(flipped: $flipped, leans: !typeSize.isAccessibilitySize, cornerRadius: corner) {
                LockScreenCanvasView(content: content, theme: profile.theme, zone: zone, face: profile.face) { plan in
                        if overflowing != plan.overflows { overflowing = plan.overflows }
                    }
                    .paperGrain(plain ? 0 : 0.05)
                    // The clock and buttons as they will sit over it, so it reads as a lock screen.
                    .overlay(alignment: .topLeading) {
                        SystemUIOverlay(zone: zone, onLightBackground: profile.theme.isLight)
                    }
                    .scaleEffect(scale)
                    .frame(width: card.width, height: card.height)
                    .clipShape(edge)
                    .overlay(edge.strokeBorder(Color(.separator)))
                    .animation(DesignTokens.Motion.themeSwap, value: profile.theme)
            } back: {
                back(profile)
                    .frame(width: card.width, height: card.height)
                    .clipShape(edge)
                    .overlay(edge.strokeBorder(Color(.separator)))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Your card")
            .accessibilityValue(Text(verbatim: content.accessibilitySummary))
            .overlay(alignment: .bottom) { flipButton.padding(.bottom, DesignTokens.Space.x2) }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var flipButton: some View {
        Button { flipped.toggle() } label: {
            Image(systemName: flipped ? "arrow.uturn.backward" : "qrcode")
                .contentTransition(.symbolEffect(.replace))
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 44, height: 44)
                .background(.regularMaterial, in: Circle())
        }
        .accessibilityLabel(flipped ? LocalizedStringKey("Your card") : LocalizedStringKey("QR card"))
        .accessibilityIdentifier("flip")
    }

    private func back(_ profile: Profile) -> some View {
        // The second language only when a translator has approved it, as on the saved QR card.
        var language = profile.homeLanguage
        if let glossary = Self.glossary, let second = profile.destinationLanguage,
           ReleaseGate.isShippable(language: second, glossary: glossary) {
            language = second
        }
        return CardBack(payload: code(for: profile), theme: profile.theme,
                        emergencyWord: Self.glossary?.ui("emergency", language: language)?.text ?? "Emergency",
                        language: language)
    }

    private func stillRight(_ profile: Profile) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.x1) {
            Text("Is this still right?").font(DesignTokens.Typeface.ui(16, weight: .bold))
            Text("It has been six months since you checked it.").font(.footnote).foregroundStyle(.secondary)
            HStack {
                Button("Yes, it is") {
                    withAnimation(DesignTokens.Motion.reveal) { profile.lastConfirmedAccurateAt = .now }
                    try? context.save()
                    reschedule(profile)
                }
                .buttonStyle(.borderedProminent)
                Button("Update it") { editing = profile }.buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Space.x2)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    /// Reads in the card's large language when its wording has been reviewed, otherwise in the owner's.
    private func readAloud(_ profile: Profile) {
        guard let glossary = Self.glossary else { return }
        var language = profile.homeLanguage
        if let second = profile.destinationLanguage, ReleaseGate.isShippable(language: second, glossary: glossary) {
            language = second
        }
        let lines = SpokenCard.lines(for: profile.cardInput, language: language, glossary: glossary)
        speechMessage = nil
        if lines.isEmpty {
            speechMessage = "Add an allergy, blood type or contact first."
        } else if !speaker.speak(lines) {
            // iOS 26 renamed the settings screen.
            if #available(iOS 26, *) {
                speechMessage = "This iPhone has no voice for that language. Add one in Settings, Accessibility, Read & Speak."
            } else {
                speechMessage = "This iPhone has no voice for that language. Add one in Settings, Accessibility, Spoken Content."
            }
        }
    }

    /// What this card's QR code would hold (English, like the saved one).
    private func code(for profile: Profile) -> QRPayloadBuilder.Result? {
        Self.glossary.map { QRPayloadBuilder.build(from: profile.triageSnapshot(glossary: $0)) }
    }

    private func add(name: String) {
        let profile = Profile(displayName: name, sortIndex: (profiles.map(\.sortIndex).max() ?? -1) + 1,
                              theme: colorScheme == .dark ? .oledObsidian : .paperWhite)
        context.insert(profile)
        activeID = profile.id.uuidString
        flipped = false
        settingUp = profile
    }

    private func saved() {
        guard let profile = active else { return }
        if profile.displayName.trimmingCharacters(in: .whitespaces).isEmpty {
            profile.displayName = String(localized: "Me")
        }
        try? context.save()
        WidgetSync.update(context)
        reschedule(profile)
        saves += 1
    }

    private func reschedule(_ profile: Profile) {
        guard remindersOn else { return }
        let id = profile.id, anchor = profile.freshnessAnchor
        Task { await ReminderScheduler.schedule(profileID: id, anchor: anchor) }
    }

    /// Who widgets and the Watch will show once this card is gone, if it is the one they show now.
    private func shownAfterDeleting(_ profile: Profile) -> Profile? {
        guard UserDefaults.standard.object(forKey: WidgetSync.enabledKey) as? Bool ?? true,
              WidgetSync.shownProfile(in: profiles, chosen: widgetsProfileID)?.id == profile.id else { return nil }
        return WidgetSync.shownProfile(in: profiles.filter { $0.id != profile.id }, chosen: widgetsProfileID)
    }

    private func delete() {
        guard let profile = deleting else { return }
        if let replacement = shownAfterDeleting(profile) {
            // The name stays on widgets and the Watch, so nobody reads someone else's card as this one.
            UserDefaults.standard.set(true, forKey: WidgetSync.namedKey)
            widgetsProfileID = replacement.id.uuidString
        }
        ReminderScheduler.cancel(profileIDs: [profile.id])
        let next = profiles.first { $0.id != profile.id }
        context.delete(profile)
        try? context.save()
        activeID = next?.id.uuidString ?? ""
        deleting = nil
        WidgetSync.update(context)
    }
}
