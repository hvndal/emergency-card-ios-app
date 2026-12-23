import WidgetKit
import SwiftUI
import AppIntents
import EmergencyCore

struct CardEntry: TimelineEntry {
    let date: Date
    let snapshot: TriageSnapshot?
}

struct CardProvider: TimelineProvider {
    /// Fictional sample for the gallery and placeholder; never a real person's data.
    static let sample = TriageSnapshot(
        profileID: UUID(), title: "Alex", bloodType: "O+", allergies: ["Penicillin", "Peanuts"],
        conditions: ["Type 1 diabetes"], medications: [], contactName: "Sam", contactPhone: "+44 7700 900123",
        destinationRegion: "JP", isOrganDonor: true, hasDirective: false, updatedAt: .now)

    private func current() -> CardEntry {
        CardEntry(date: .now, snapshot: SnapshotStore.defaultFileURL().flatMap(SnapshotStore.read(from:)))
    }

    func placeholder(in context: Context) -> CardEntry { CardEntry(date: .now, snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (CardEntry) -> Void) {
        completion(context.isPreview ? CardEntry(date: .now, snapshot: Self.sample) : current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CardEntry>) -> Void) {
        completion(Timeline(entries: [current()], policy: .never))   // the app reloads on every edit
    }
}

struct CardWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CardEntry

    private var coral: Color { Color(red: 0.85, green: 0.41, blue: 0.31) }

    var body: some View {
        if let s = entry.snapshot {
            content(s)
        } else {
            Label("Open to set up", systemImage: "cross.case")
                .font(.caption)
                .containerBackground(.background, for: .widget)
        }
    }

    @ViewBuilder
    private func content(_ s: TriageSnapshot) -> some View {
        let allergies = s.allergies.isEmpty ? String(localized: "None listed") : s.allergies.joined(separator: ", ")
        let line: String = [allergies, s.bloodType ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Image(systemName: "cross.fill").font(.caption2)
                Text(s.bloodType ?? "–").font(.headline)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Blood type")
            .accessibilityValue(Text(verbatim: SpokenCard.spokenBloodType(s.bloodType ?? "–")))
            .containerBackground(.clear, for: .widget)
        case .accessoryInline:
            Text("Allergies: \(line)").containerBackground(.clear, for: .widget)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 0) {
                    Text("ALLERGIES · \(s.bloodType ?? "")")
                    if !s.title.isEmpty { Text(verbatim: " · \(s.title)") }
                }
                .font(.caption2.bold()).lineLimit(1).widgetAccentable()
                Text(allergies).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
            }
            .containerBackground(.clear, for: .widget)
        default:
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    if !s.title.isEmpty {
                        Text(verbatim: s.title).font(.caption2.bold()).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Text("ALLERGIES").font(.caption2.bold()).foregroundStyle(coral).widgetAccentable()
                    Text(allergies).font(.headline).foregroundStyle(.primary).lineLimit(3).minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    Text(s.bloodType ?? "–").font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(coral)
                }
                if family == .systemMedium {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CALL").font(.caption2.bold()).foregroundStyle(coral).widgetAccentable()
                        Text(s.contactName ?? String(localized: "No contact")).font(.subheadline.bold()).foregroundStyle(.primary)
                        Text(verbatim: s.contactPhone ?? "").font(.subheadline).foregroundStyle(.primary)
                        Spacer(minLength: 0)
                        Text(s.conditions.joined(separator: ", ")).font(.caption).foregroundStyle(.primary).lineLimit(2)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(.background, for: .widget)
        }
    }
}

struct EmergencyCardWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmergencyCard", provider: CardProvider()) { CardWidgetView(entry: $0) }
            .configurationDisplayName("Emergency card")
            .description("Show allergies, blood type and who to call.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct EmergencyCardControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "EmergencyCardControl") {
            ControlWidgetButton(action: OpenCardIntent(target: .card)) {
                Label("Emergency card", systemImage: "cross.case.fill")
            }
        }
        .displayName("Emergency card")
        .description("Open your card from Control Center or the Lock Screen.")
    }
}

@main
struct EmergencyWidgetBundle: WidgetBundle {
    var body: some Widget {
        EmergencyCardWidget()
        EmergencyCardControl()
    }
}
