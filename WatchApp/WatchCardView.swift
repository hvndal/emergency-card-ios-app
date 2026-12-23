import SwiftUI
import WatchKit
import EmergencyCore

struct WatchCardView: View {
    let model: WatchModel

    private let coral = Color(red: 0.92, green: 0.47, blue: 0.36)

    var body: some View {
        if let card = model.snapshot {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if !card.allergies.isEmpty {
                        block("Allergies") { Text(verbatim: card.allergies.joined(separator: ", ")).font(.headline) }
                    }
                    if let blood = card.bloodType {
                        block("Blood type") {
                            Text(verbatim: blood).font(.system(size: 36, weight: .bold, design: .serif))
                        }
                    }
                    if !card.conditions.isEmpty {
                        block("Conditions") { Text(verbatim: card.conditions.joined(separator: ", ")) }
                    }
                    if !card.medications.isEmpty {
                        block("Medicines") {
                            Text(verbatim: card.medications.map(\.displayName).joined(separator: ", "))
                        }
                    }
                    if let notes = card.notes {
                        block("Notes") { Text(verbatim: notes) }
                    }
                    contact(card)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
            }
            .navigationTitle(Text(verbatim: card.title.isEmpty ? String(localized: "Emergency card") : card.title))
        } else {
            ContentUnavailableView("No card yet", systemImage: "cross.case",
                                   description: Text("Open Emergency Card on your iPhone."))
        }
    }

    /// Name and number both, so someone else can dial it from their own phone if the Watch can't.
    @ViewBuilder
    private func contact(_ card: TriageSnapshot) -> some View {
        let name = card.contactName ?? ""
        let phone = card.contactPhone ?? ""
        let digits = PhoneNumber.dialable(phone)
        if !digits.isEmpty, let url = URL(string: "tel:\(digits)") {
            Button { WKApplication.shared().openSystemURL(url) } label: {
                Label {
                    VStack(alignment: .leading) {
                        if !name.isEmpty { Text(verbatim: name) }
                        Text(verbatim: BidiText.isolateLTR(phone)).font(.footnote)
                    }
                } icon: { Image(systemName: "phone.fill") }
            }
            .tint(.green)
        } else if !name.isEmpty {
            block("Emergency contact") { Text(verbatim: name) }
        }
    }

    private func block(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2.bold()).textCase(.uppercase).foregroundStyle(coral)
            content()
        }
    }
}
