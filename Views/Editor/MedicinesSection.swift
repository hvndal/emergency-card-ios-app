import SwiftUI
import SwiftData
import EmergencyCore

/// Medicines as typed or scanned, with a generic name only where it honestly fits. Shared by the first
/// setup and the full editor, so both follow the same matching rules.
struct MedicinesSection: View {
    @Environment(\.modelContext) private var context
    @Bindable var profile: Profile
    /// Text still in the box; the screen keeps it with `keep` when it closes.
    @Binding var typed: String
    /// Off on the setup screen, whose title already says it.
    var titled = true
    @State private var scanning = false

    private static let drugs = try? INNIndex.bundled()

    var body: some View {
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
                TextField("Brand or medicine name", text: $typed)
                    .onSubmit { Self.keep($typed, on: profile) }
                if !typed.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button("Add", systemImage: "plus.circle.fill") { Self.keep($typed, on: profile) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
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
                    .sheet(isPresented: $scanning) {
                        LabelScannerView { name, inn in
                            profile.medications.append(MedicationItem(name: name, confirmedINN: inn, addedViaScan: true))
                        }
                    }
            }
        } header: {
            if titled { Text("Medicines") }
        } footer: {
            Text("Generic names are a draft reference, not medical advice. Check yours with a pharmacist or doctor.")
        }
    }

    /// Only suggestions that honestly fit what was typed: "Tylenol 3" is kept exactly as written. A name that
    /// means different medicines abroad is offered for its warning, and added without a generic name.
    private var suggestions: [DrugEntry] {
        guard let drugs = Self.drugs else { return [] }
        return drugs.suggestions(for: typed)
            .filter { $0.variesByMarket || drugs.resolve($0, for: typed).inn != nil }
    }

    private func add(_ drug: DrugEntry) {
        guard let pick = Self.drugs?.resolve(drug, for: typed) else { return }
        profile.medications.append(MedicationItem(name: pick.name, confirmedINN: pick.inn))
        typed = ""
    }

    /// Adds what was typed exactly as written, without a generic name.
    @MainActor
    static func keep(_ typed: Binding<String>, on profile: Profile) {
        let name = typed.wrappedValue.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        profile.medications.append(MedicationItem(name: name, confirmedINN: nil))
        typed.wrappedValue = ""
    }
}
