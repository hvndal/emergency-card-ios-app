import SwiftUI
import SwiftData
import EmergencyCore

struct RootView: View {
    @AppStorage("onboarding.seen") private var seenOnboarding = false

    var body: some View {
        Group {
            if seenOnboarding {
                HomeView()
            } else {
                OnboardingView { withAnimation(DesignTokens.Motion.reveal) { seenOnboarding = true } }
                    .transition(.opacity)
            }
        }
        .tint(.brand)
    }
}

/// The card is the home screen: see it, change it, save it.
struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Profile.sortIndex) private var profiles: [Profile]
    @AppStorage("profiles.activeID") private var activeID = ""
    @AppStorage(ReminderScheduler.enabledKey) private var remindersOn = false
    @State private var editing: Profile?
    @State private var deleting: Profile?
    @State private var ring = 0
    @State private var speaker = CardSpeaker()
    @State private var speechMessage: LocalizedStringResource?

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
            .sheet(item: $editing, onDismiss: { saved() }) { ProfileEditorView(profile: $0) }
            .confirmationDialog("Delete this card?", isPresented: Binding(get: { deleting != nil },
                                                                          set: { if !$0 { deleting = nil } })) {
                Button("Delete", role: .destructive) { delete() }
            } message: {
                Text("Its details are removed from this iPhone. This can't be undone.")
            }
        }
        .onChange(of: activeID) { WidgetSync.update(active) }
        .onChange(of: scenePhase) { _, phase in if phase != .active { speaker.stop() } }
        .task { WidgetSync.update(active) }
    }

    private var empty: some View {
        VStack(spacing: DesignTokens.Space.x3) {
            BoilingArt(name: "ArtCard").frame(maxHeight: 240).modifier(Ring(trigger: ring))
            Text("No card yet").font(DesignTokens.Typeface.display(30))
            Text("Two minutes: allergies, blood type and who to call.")
                .font(DesignTokens.Typeface.ui(16)).foregroundStyle(.secondary)
            Button("Make my card") { add(name: String(localized: "Me")) }
                .buttonStyle(SquishButtonStyle())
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
                Button("Delete this card", systemImage: "trash", role: .destructive) { deleting = current }
            }
        } label: {
            Label { Text(verbatim: current.displayName) } icon: { Image(systemName: "person.2") }
        }
    }

    private func card(_ profile: Profile) -> some View {
        VStack(spacing: DesignTokens.Space.x2) {
            if FreshnessPolicy.isDue(anchor: profile.freshnessAnchor, now: .now) { stillRight(profile) }
            if let glossary = Self.glossary {
                preview(CardContentBuilder.make(profile.cardInput, glossary: glossary, directory: Self.directory), profile)
            }
            HStack(spacing: DesignTokens.Space.x3) {
                NavigationLink {
                    LockScreenSimulatorView(input: profile.cardInput,
                                            theme: Binding(get: { profile.theme }, set: { profile.theme = $0 }),
                                            face: Binding(get: { profile.face }, set: { profile.face = $0 }))
                } label: {
                    Label("Try it on a lock screen", systemImage: "iphone")
                }
                .accessibilityIdentifier("simulator")
                Button {
                    speaker.isSpeaking ? speaker.stop() : readAloud(profile)
                } label: {
                    Label(speaker.isSpeaking ? LocalizedStringKey("Stop") : LocalizedStringKey("Read aloud"),
                          systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                }
                .symbolEffect(.variableColor.iterative, isActive: speaker.isSpeaking)
            }
            .font(DesignTokens.Typeface.ui(15, weight: .semibold))
            if let speechMessage { Text(speechMessage).font(.footnote).foregroundStyle(.secondary) }
            HStack(spacing: DesignTokens.Space.x2) {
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
            let size = LockScreenProfile.standard
            let scale = min(geo.size.width / size.width, geo.size.height / size.height)
            let plain = profile.theme == .oledObsidian || profile.theme == .paperWhite
            LockScreenCanvasView(content: content, theme: profile.theme,
                                 zone: SafeZone.make(profile: size), face: profile.face)
                .paperGrain(plain ? 0 : 0.05)
                .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 44, style: .continuous).strokeBorder(Color(.separator)))
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
                .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
                .animation(DesignTokens.Motion.themeSwap, value: profile.theme)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your card")
        .accessibilityValue(Text(verbatim: spoken(content)))
    }

    private func spoken(_ content: CardContent) -> String {
        ((content.allergies.map(\.primary)) + [content.bloodType, content.contactName, content.contactPhone]
            .compactMap { $0 }).joined(separator: ", ")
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
        let lines = SpokenCard.sentences(for: profile.cardInput, language: language, glossary: glossary)
        speechMessage = nil
        if lines.isEmpty {
            speechMessage = "Add an allergy, blood type or contact first."
        } else if !speaker.speak(lines, voiceLanguage: SpokenCard.voiceLanguage(for: language)) {
            speechMessage = "This iPhone has no voice for that language. Add one in Settings, Accessibility, Spoken Content."
        }
    }

    private func add(name: String) {
        let profile = Profile(displayName: name, sortIndex: (profiles.map(\.sortIndex).max() ?? -1) + 1,
                              theme: colorScheme == .dark ? .oledObsidian : .paperWhite)
        context.insert(profile)
        activeID = profile.id.uuidString
        editing = profile
    }

    private func saved() {
        guard let profile = active else { return }
        if profile.displayName.trimmingCharacters(in: .whitespaces).isEmpty {
            profile.displayName = String(localized: "Me")
        }
        try? context.save()
        WidgetSync.update(profile)
        reschedule(profile)
    }

    private func reschedule(_ profile: Profile) {
        guard remindersOn else { return }
        let id = profile.id, anchor = profile.freshnessAnchor
        Task { await ReminderScheduler.schedule(profileID: id, anchor: anchor) }
    }

    private func delete() {
        guard let profile = deleting else { return }
        ReminderScheduler.cancel(profileIDs: [profile.id])
        let next = profiles.first { $0.id != profile.id }
        context.delete(profile)
        try? context.save()
        activeID = next?.id.uuidString ?? ""
        deleting = nil
        WidgetSync.update(next)
    }
}
