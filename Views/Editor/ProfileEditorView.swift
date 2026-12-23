import SwiftUI
import SwiftData
import Translation
import EmergencyCore

/// The fill-in form. Nothing is compulsory; a gentle nudge asks for allergies and a contact.
struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Bindable var profile: Profile

    @State private var newAllergy = ""
    @State private var newCondition = ""
    @State private var newMedicine = ""
    @State private var scanning = false
    @State private var healthMessage: LocalizedStringResource?
    @State private var translating = false
    @State private var draftTranslation: String?
    /// The medical and contact details as the editor opened, to tell a real review from a look.
    @State private var opened: CardInput?

    private static let glossary = try? GlossaryStore.bundled()
    private static let directory = try? EmergencyNumberDirectory.bundled()
    private static let drugs = try? INNIndex.bundled()
    /// Sorted by the names shown, in the owner's language.
    private static let countries: [(code: String, name: String)] = (directory?.allCountries ?? [])
        .map { ($0.code, Locale.current.localizedString(forRegionCode: $0.code) ?? $0.name) }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    private let bloodTypes = ["O+", "O-", "A+", "A-", "B+", "B-", "AB+", "AB-"]

    var body: some View {
        NavigationStack {
            Form {
                if profile.allergyIDs.isEmpty && profile.customAllergies.isEmpty || (profile.contactPhone ?? "").isEmpty {
                    Label("Most useful to a stranger: your allergies and someone to call.", systemImage: "lightbulb")
                        .font(DesignTokens.Typeface.ui(14))
                }
                Section("This card is for") {
                    TextField("Me, Mum, Dad…", text: $profile.displayName)
                }
                terms("Severe allergies", .allergy, ids: $profile.allergyIDs, custom: $profile.customAllergies, text: $newAllergy)
                blood
                Section("Emergency contact") {
                    TextField("Name", text: optional(\.contactName)).textContentType(.name)
                    TextField("Phone, with country code", text: optional(\.contactPhone))
                        .textContentType(.telephoneNumber).keyboardType(.phonePad)
                }
                destination
                terms("Medical conditions", .condition, ids: $profile.conditionIDs, custom: $profile.customConditions, text: $newCondition)
                medicines
                notes
                Section("Extras") {
                    Toggle("Organ donor", isOn: $profile.isOrganDonor)
                    Picker("Picture", selection: Binding(get: { profile.face }, set: { profile.face = $0 })) {
                        Text("Adult").tag(CardFace.adult)
                        Text("Child").tag(CardFace.kid)
                        Text("No picture").tag(CardFace.none)
                    }
                    Picker("Look", selection: Binding(get: { profile.theme }, set: { profile.theme = $0 })) {
                        ForEach(CardThemeID.allCases) { Text($0.displayName).tag($0) }
                    }
                }
            }
            .navigationTitle("Your card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { finish() }
                        .accessibilityIdentifier("done")
                }
            }
            .sheet(isPresented: $scanning) {
                LabelScannerView { name, inn in
                    profile.medications.append(MedicationItem(name: name, confirmedINN: inn, addedViaScan: true))
                }
            }
            .translationPresentation(isPresented: $translating, text: profile.customNotes) { draftTranslation = $0 }
            .onChange(of: profile.customNotes) {
                // A confirmed translation only ever matches the words it was made from.
                profile.confirmedNoteTranslation = nil
                draftTranslation = nil
            }
        }
        // Done is the only way out, so nothing typed is lost.
        .interactiveDismissDisabled()
        .onAppear { if opened == nil { opened = medical(profile.cardInput) } }
        // "Show my card" from Siri or the Control: save, close and show the card.
        .onChange(of: CardRouter.shared.requests) { finish() }
    }

    private func finish() {
        // Keep anything typed but not yet entered.
        addTyped($newAllergy, to: $profile.customAllergies)
        addTyped($newCondition, to: $profile.customConditions)
        addMedicine()
        // Only a change to what a responder reads restarts the six-month check.
        if opened != medical(profile.cardInput) { profile.touch() }
        try? context.save()
        dismiss()
    }

    private func medical(_ input: CardInput) -> CardInput {
        var input = input
        input.homeLanguage = ""
        input.destinationLanguage = nil
        input.region = nil
        input.confirmedNoteTranslation = nil
        input.confirmedNoteTranslationLanguage = nil
        return input
    }

    private var blood: some View {
        Section("Blood type") {
            Picker("Blood type", selection: Binding(get: { profile.bloodType ?? "" },
                                                    set: { profile.bloodType = $0.isEmpty ? nil : $0 })) {
                Text("Not sure").tag("")
                ForEach(bloodTypes, id: \.self) { Text(verbatim: $0).tag($0) }
            }
            if HealthImporter.isAvailable {
                Button("Fill in from Apple Health", systemImage: "heart.text.square") {
                    Task { await importBloodType() }
                }
            }
            if let healthMessage { Text(healthMessage).font(.footnote).foregroundStyle(.secondary) }
        }
    }

    private func importBloodType() async {
        do {
            if let type = try await HealthImporter.bloodType() {
                profile.bloodType = type
                healthMessage = "Filled in from Apple Health."
            } else {
                healthMessage = "Apple Health has no blood type to share. Pick it here instead."
            }
        } catch {
            healthMessage = "Couldn't read Apple Health. Pick your blood type here."
        }
    }

    private var secondLanguages: [String] {
        guard let glossary = Self.glossary else { return [] }
        return SecondLanguage.options(home: profile.homeLanguage, glossary: glossary,
                                      reviewedOnly: ReleaseGate.reviewedOnly)
    }

    private var destination: some View {
        Section {
            Picker("Country", selection: Binding(get: { profile.destinationRegion ?? "" },
                                                 set: { profile.destinationRegion = $0.isEmpty ? nil : $0 })) {
                Text("None").tag("")
                ForEach(Self.countries, id: \.code) { country in
                    Text(verbatim: country.name).tag(country.code)
                }
            }
            .pickerStyle(.navigationLink)
            if !secondLanguages.isEmpty {
                Picker("Second language", selection: Binding(get: { profile.destinationLanguage ?? "" },
                                                             set: { setSecondLanguage($0) })) {
                    Text("None").tag("")
                    ForEach(secondLanguages, id: \.self) { Text(verbatim: languageName($0)).tag($0) }
                }
                if let region = profile.destinationRegion, let usual = SecondLanguage.suggested(forRegion: region),
                   secondLanguages.contains(usual), profile.destinationLanguage != usual {
                    Button("Add \(languageName(usual)), spoken there") { setSecondLanguage(usual) }
                }
            }
        } header: {
            Text("Where you're going")
        } footer: {
            Text("The card shows that country's emergency numbers.")
        }
    }

    private func setSecondLanguage(_ code: String) {
        profile.destinationLanguage = code.isEmpty ? nil : code
        profile.confirmedNoteTranslation = nil
        draftTranslation = nil
    }

    private func languageName(_ code: String) -> String {
        Locale.current.localizedString(forIdentifier: code) ?? code
    }

    private var notes: some View {
        Section {
            TextField("Anything a responder should know", text: $profile.customNotes, axis: .vertical)
                .lineLimit(2...5)
            if let language = profile.destinationLanguage, !profile.customNotes.isEmpty {
                if let confirmed = profile.confirmedNoteTranslation, profile.confirmedNoteTranslationLanguage == language {
                    Text(verbatim: confirmed)
                    Button("Remove translation", role: .destructive) { profile.confirmedNoteTranslation = nil }
                } else if let draft = draftTranslation {
                    Text(verbatim: draft)
                    Button("I checked it is \(languageName(language)): use it") {
                        profile.confirmedNoteTranslation = draft
                        profile.confirmedNoteTranslationLanguage = language
                        draftTranslation = nil
                    }
                }
                Button("Draft a translation", systemImage: "translate") { translating = true }
            }
        } header: {
            Text("Notes")
        } footer: {
            Text("Anyone holding your locked phone can read this. Leave out passport and insurance numbers. Translations are made by Apple and marked as machine translation.")
        }
    }

    private func optional(_ key: ReferenceWritableKeyPath<Profile, String?>) -> Binding<String> {
        Binding(get: { profile[keyPath: key] ?? "" }, set: { profile[keyPath: key] = $0.isEmpty ? nil : $0 })
    }

    /// Curated terms are picked from a list (so they can be translated); anything else is kept as typed.
    @ViewBuilder
    private func terms(_ title: LocalizedStringKey, _ section: GlossaryStore.Section, ids: Binding<[String]>,
                       custom: Binding<[String]>, text: Binding<String>) -> some View {
        Section(title) {
            ForEach(ids.wrappedValue, id: \.self) { id in Text(verbatim: termName(section, id)) }
                .onDelete { ids.wrappedValue.remove(atOffsets: $0) }
            ForEach(custom.wrappedValue, id: \.self) { Text(verbatim: $0) }
                .onDelete { custom.wrappedValue.remove(atOffsets: $0) }
            Menu("Choose from the list") {
                ForEach((Self.glossary?.ids(section) ?? []).filter { !ids.wrappedValue.contains($0) }
                    .sorted { termName(section, $0).localizedCompare(termName(section, $1)) == .orderedAscending },
                        id: \.self) { id in
                    Button(termName(section, id)) { ids.wrappedValue.append(id) }
                }
            }
            HStack {
                TextField("Or type another", text: text).onSubmit { addTyped(text, to: custom) }
                if !text.wrappedValue.trimmingCharacters(in: .whitespaces).isEmpty {
                    addButton { addTyped(text, to: custom) }
                }
            }
        }
    }

    private func addTyped(_ text: Binding<String>, to list: Binding<[String]>) {
        let value = text.wrappedValue.trimmingCharacters(in: .whitespaces)
        if !value.isEmpty && !list.wrappedValue.contains(value) { list.wrappedValue.append(value) }
        text.wrappedValue = ""
    }

    private func addButton(_ action: @escaping @MainActor () -> Void) -> some View {
        Button("Add", systemImage: "plus.circle.fill", action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
    }

    /// Terms are listed in the owner's language where the glossary has it, English otherwise. Until a
    /// translator signs a language off, the English original sits beside it, so a wrong translation
    /// can't quietly make someone pick the wrong allergy.
    private func termName(_ section: GlossaryStore.Section, _ id: String) -> String {
        Self.glossary?.cardText(section, id: id, language: profile.homeLanguage) ?? id
    }

    private var medicines: some View {
        Section {
            ForEach(profile.medications.sorted { $0.name < $1.name }) { item in
                VStack(alignment: .leading) {
                    Text(verbatim: item.name)
                    if let inn = item.confirmedINN { Text(verbatim: inn).font(.caption).foregroundStyle(.secondary) }
                }
                .swipeActions {
                    Button("Delete", role: .destructive) {
                        profile.medications.removeAll { $0.id == item.id }
                        context.delete(item)
                    }
                }
            }
            HStack {
                TextField("Brand or medicine name", text: $newMedicine).onSubmit { addMedicine() }
                if !newMedicine.trimmingCharacters(in: .whitespaces).isEmpty {
                    addButton { addMedicine() }
                }
            }
            ForEach(suggestions) { drug in
                Button { add(drug) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        if drug.variesByMarket {
                            Text(verbatim: drug.brand)
                        } else {
                            Text("\(drug.brand) is \(drug.displayName)")
                        }
                        DrugNotes(drug: drug)
                    }
                }
            }
            if LabelScannerView.isSupported {
                Button("Scan a medicine label", systemImage: "text.viewfinder") { scanning = true }
            }
        } header: {
            Text("Medicines")
        } footer: {
            Text("Generic names are a draft reference, not medical advice. Check yours with a pharmacist or doctor.")
        }
    }

    /// Only suggestions that honestly fit what was typed: "Tylenol 3" is kept exactly as written. A name that
    /// means different medicines abroad is offered for its warning, and added without a generic name.
    private var suggestions: [DrugEntry] {
        guard let drugs = Self.drugs else { return [] }
        return drugs.suggestions(for: newMedicine)
            .filter { $0.variesByMarket || drugs.resolve($0, for: newMedicine).inn != nil }
    }

    private func add(_ drug: DrugEntry) {
        guard let pick = Self.drugs?.resolve(drug, for: newMedicine) else { return }
        profile.medications.append(MedicationItem(name: pick.name, confirmedINN: pick.inn))
        newMedicine = ""
    }

    private func addMedicine() {
        let name = newMedicine.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        profile.medications.append(MedicationItem(name: name, confirmedINN: nil))
        newMedicine = ""
    }
}
