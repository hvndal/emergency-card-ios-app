import SwiftUI
import SwiftData
import EmergencyCore

/// The first fill-in: one question per screen, all of it optional, each answer kept as it is given.
struct SetupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Bindable var profile: Profile

    enum Step: Int, CaseIterable, Hashable { case who, allergies, blood, contact, medicines, conditions, place }
    private enum Field { case contactName, phone }

    @State private var path: [Step] = []
    @State private var newAllergy = ""
    @State private var newCondition = ""
    @State private var newMedicine = ""
    @State private var healthMessage: LocalizedStringResource?
    @State private var search = ""
    @FocusState private var focus: Field?

    private static let glossary = try? GlossaryStore.bundled()
    /// The ones asked about most; the rest are one tap further, in the list.
    private static let commonAllergies = ["penicillin", "peanuts", "tree_nuts", "shellfish", "latex", "nsaids",
                                          "aspirin", "bee_venom", "sulfonamides", "iodine_contrast", "eggs", "milk"]
    private static let commonConditions = ["type1_diabetes", "type2_diabetes", "epilepsy", "asthma",
                                           "anticoagulant", "pacemaker", "coronary_artery_disease", "hypertension",
                                           "anaphylaxis_risk", "adrenal_insufficiency", "dementia", "pregnancy"]

    var body: some View {
        NavigationStack(path: $path) {
            page(.who)
                .navigationDestination(for: Step.self) { page($0) }
        }
        // Done is the only way out, so nothing typed is lost.
        .interactiveDismissDisabled()
        .sensoryFeedback(.selection, trigger: choices)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: path.count)
        // "Show my card" from Siri or the Control: save, close and show the card.
        .onChange(of: CardRouter.shared.requests) { finish() }
    }

    /// Changes whenever something is picked, for the selection haptic.
    private var choices: String {
        "\(profile.allergyIDs)\(profile.customAllergies)\(profile.conditionIDs)\(profile.customConditions)"
            + "\(profile.bloodType ?? "")\(profile.destinationRegion ?? "")\(profile.faceRaw)\(profile.medications.count)"
    }

    private func page(_ step: Step) -> some View {
        Group {
            switch step {
            case .who: who
            case .allergies:
                terms(.allergy, ids: $profile.allergyIDs, custom: $profile.customAllergies, typed: $newAllergy,
                      common: Self.commonAllergies)
            case .blood: blood
            case .contact: contact
            case .medicines: Form { MedicinesSection(profile: profile, typed: $newMedicine, titled: false) }
            case .conditions:
                terms(.condition, ids: $profile.conditionIDs, custom: $profile.customConditions, typed: $newCondition,
                      common: Self.commonConditions)
            case .place: place
            }
        }
        .navigationTitle(title(step))
        .navigationBarTitleDisplayMode(.large)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { nextButton(step) }
        .toolbar {
            ToolbarItem(placement: .principal) {
                StepProgress(step: step.rawValue + 1, count: Step.allCases.count)
            }
            if step != Step.allCases.last {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { finish() }
                }
            }
        }
    }

    private func title(_ step: Step) -> LocalizedStringKey {
        switch step {
        case .who: "This card is for"
        case .allergies: "Severe allergies"
        case .blood: "Blood type"
        case .contact: "Emergency contact"
        case .medicines: "Medicines"
        case .conditions: "Medical conditions"
        case .place: "Where you're going"
        }
    }

    private func nextButton(_ step: Step) -> some View {
        Button(step == Step.allCases.last ? LocalizedStringKey("Done") : LocalizedStringKey("Next")) {
            keepTyped()
            focus = nil
            if let next = Step(rawValue: step.rawValue + 1) { path.append(next) } else { finish() }
        }
        .buttonStyle(SquishButtonStyle())
        .accessibilityIdentifier("next-\(step.rawValue)")
        .padding(.horizontal, DesignTokens.Grid.margin)
        .padding(.vertical, DesignTokens.Space.x1)
        .background(.bar)
    }

    private func keepTyped() {
        addTypedTerm($newAllergy, to: $profile.customAllergies)
        addTypedTerm($newCondition, to: $profile.customConditions)
        MedicinesSection.keep($newMedicine, on: profile)
    }

    private func finish() {
        keepTyped()
        profile.touch()
        try? context.save()
        dismiss()
    }

    // MARK: - Screens

    private var who: some View {
        Form {
            Section {
                TextField("Me, Mum, Dad…", text: $profile.displayName)
                    .font(DesignTokens.Typeface.ui(20, weight: .semibold))
                    .submitLabel(.done)
            }
            Section("Picture") {
                HStack(spacing: DesignTokens.Space.x2) {
                    faceChoice(.adult, "Adult")
                    faceChoice(.kid, "Child")
                    faceChoice(CardFace.none, "No picture")
                }
            }
        }
    }

    private func faceChoice(_ face: CardFace, _ name: LocalizedStringKey) -> some View {
        let isOn = profile.face == face
        let shape = RoundedRectangle(cornerRadius: DesignTokens.Radius.control, style: .continuous)
        return Button { profile.face = face } label: {
            VStack(spacing: 6) {
                if face.assetName == nil {
                    Image(systemName: "person.slash").font(.system(size: 30)).foregroundStyle(Color.secondary)
                        .frame(width: 64, height: 64)
                } else {
                    FaceBadge(face: face, size: 64)
                }
                Text(name).font(DesignTokens.Typeface.ui(13, weight: .semibold)).foregroundStyle(Color.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignTokens.Space.x1)
            .background(isOn ? Color.brand.opacity(0.14) : Color.clear, in: shape)
            .overlay(shape.strokeBorder(isOn ? Color.brand : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func terms(_ section: GlossaryStore.Section, ids: Binding<[String]>, custom: Binding<[String]>,
                       typed: Binding<String>, common: [String]) -> some View {
        let all = Self.glossary?.ids(section) ?? []
        let shown = common.filter { all.contains($0) } + ids.wrappedValue.filter { !common.contains($0) }
        let rest = all.filter { !shown.contains($0) }
            .sorted { name(section, $0).localizedCompare(name(section, $1)) == .orderedAscending }
        return Form {
            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                    ForEach(shown, id: \.self) { id in
                        chip(name(section, id), isOn: ids.wrappedValue.contains(id)) {
                            if ids.wrappedValue.contains(id) {
                                ids.wrappedValue.removeAll { $0 == id }
                            } else {
                                ids.wrappedValue.append(id)
                            }
                        }
                        .accessibilityIdentifier("term-\(id)")
                    }
                    ForEach(custom.wrappedValue, id: \.self) { value in
                        chip(value, isOn: true) { custom.wrappedValue.removeAll { $0 == value } }
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section {
                Menu("Choose from the list") {
                    ForEach(rest, id: \.self) { id in
                        Button(name(section, id)) { ids.wrappedValue.append(id) }
                    }
                }
                HStack {
                    TextField("Or type another", text: typed).onSubmit { addTypedTerm(typed, to: custom) }
                    if !typed.wrappedValue.trimmingCharacters(in: .whitespaces).isEmpty {
                        Button("Add", systemImage: "plus.circle.fill") { addTypedTerm(typed, to: custom) }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    private func name(_ section: GlossaryStore.Section, _ id: String) -> String {
        Self.glossary?.cardText(section, id: id, language: profile.homeLanguage) ?? id
    }

    private var blood: some View {
        Form {
            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(Profile.bloodTypes, id: \.self) { type in
                        chip(BidiText.isolateLTR(type), isOn: profile.bloodType == type, showsCheck: false) {
                            profile.bloodType = type
                        }
                        .accessibilityIdentifier("blood-\(type)")
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                chip(String(localized: "Not sure"), isOn: profile.bloodType == nil) { profile.bloodType = nil }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            if HealthImporter.isAvailable {
                Section {
                    Button("Fill in from Apple Health", systemImage: "heart.text.square") {
                        Task { healthMessage = await profile.fillBloodTypeFromHealth() }
                    }
                    if let healthMessage { Text(healthMessage).font(.footnote).foregroundStyle(.secondary) }
                }
            }
        }
    }

    private var contact: some View {
        Form {
            Section {
                TextField("Name", text: optional(\.contactName))
                    .textContentType(.name)
                    .focused($focus, equals: .contactName)
                    .submitLabel(.next)
                    .onSubmit { focus = .phone }
                TextField("Phone, with country code", text: optional(\.contactPhone))
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
                    .focused($focus, equals: .phone)
            }
        }
    }

    private func optional(_ key: ReferenceWritableKeyPath<Profile, String?>) -> Binding<String> {
        Binding(get: { profile[keyPath: key] ?? "" }, set: { profile[keyPath: key] = $0.isEmpty ? nil : $0 })
    }

    private var place: some View {
        let here = Countries.all.first { $0.code == Locale.current.region?.identifier }
        let matches = Countries.all.filter { search.isEmpty || $0.name.localizedStandardContains(search) }
        return Form {
            if search.isEmpty {
                Section {
                    country(String(localized: "None"), code: nil)
                    if let here { country(here.name, code: here.code) }
                } footer: {
                    Text("The card shows that country's emergency numbers.")
                }
            }
            Section {
                ForEach(matches, id: \.code) { country($0.name, code: $0.code) }
            }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
    }

    private func country(_ name: String, code: String?) -> some View {
        let isOn = profile.destinationRegion == code
        return Button { profile.destinationRegion = code } label: {
            HStack {
                Text(verbatim: name).foregroundStyle(Color.primary)
                Spacer()
                if isOn { Image(systemName: "checkmark").foregroundStyle(Color.brandText) }
            }
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func chip(_ title: String, isOn: Bool, showsCheck: Bool = true,
                      action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if isOn && showsCheck {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                        .transition(.scale.combined(with: .opacity))
                }
                Text(verbatim: title).multilineTextAlignment(.center)
            }
            .font(DesignTokens.Typeface.ui(15, weight: .bold))
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isOn ? Color.brand : Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: DesignTokens.Radius.control, style: .continuous))
            .animation(DesignTokens.Motion.reveal, value: isOn)
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The bar slides on from where the screen before left it.
private struct StepProgress: View {
    let step: Int
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Int?

    var body: some View {
        ProgressView(value: Double(shown ?? max(step - 1, 0)), total: Double(count))
            .frame(width: 120)
            .onAppear { withAnimation(reduceMotion ? nil : DesignTokens.Motion.reveal) { shown = step } }
    }
}

/// Adds a typed allergy or condition once, and empties the box.
@MainActor
func addTypedTerm(_ text: Binding<String>, to list: Binding<[String]>) {
    let value = text.wrappedValue.trimmingCharacters(in: .whitespaces)
    if !value.isEmpty && !list.wrappedValue.contains(value) { list.wrappedValue.append(value) }
    text.wrappedValue = ""
}

/// Countries with emergency numbers, named in the owner's language.
enum Countries {
    static let all: [(code: String, name: String)] = ((try? EmergencyNumberDirectory.bundled())?.allCountries ?? [])
        .map { ($0.code, Locale.current.localizedString(forRegionCode: $0.code) ?? $0.name) }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
}

extension Profile {
    static let bloodTypes = ["O+", "O-", "A+", "A-", "B+", "B-", "AB+", "AB-"]

    /// Copies the blood type from Apple Health and says what happened.
    @MainActor
    func fillBloodTypeFromHealth() async -> LocalizedStringResource {
        do {
            if let type = try await HealthImporter.bloodType() {
                bloodType = type
                return "Filled in from Apple Health."
            }
            return "Apple Health has no blood type to share. Pick it here instead."
        } catch {
            return "Couldn't read Apple Health. Pick your blood type here."
        }
    }
}
