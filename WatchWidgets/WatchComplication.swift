import WidgetKit
import SwiftUI
import EmergencyCore

struct WatchEntry: TimelineEntry {
    let date: Date
    let snapshot: TriageSnapshot?
}

struct WatchProvider: TimelineProvider {
    static let sample = TriageSnapshot(
        profileID: UUID(), title: "Alex", bloodType: "O+", allergies: ["Penicillin", "Peanuts"], conditions: [],
        medications: [], contactName: nil, contactPhone: nil, destinationRegion: nil, isOrganDonor: false,
        hasDirective: false, updatedAt: .now)

    private func current() -> WatchEntry {
        WatchEntry(date: .now, snapshot: SnapshotStore.defaultFileURL().flatMap(SnapshotStore.read(from:)))
    }

    func placeholder(in context: Context) -> WatchEntry { WatchEntry(date: .now, snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (WatchEntry) -> Void) {
        completion(context.isPreview ? WatchEntry(date: .now, snapshot: Self.sample) : current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchEntry>) -> Void) {
        completion(Timeline(entries: [current()], policy: .never))
    }
}

struct WatchComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchEntry

    var body: some View {
        let blood = entry.snapshot?.bloodType ?? "–"
        let allergies = entry.snapshot?.allergies.joined(separator: ", ") ?? ""
        let line: String = [allergies.isEmpty ? "–" : allergies, blood].joined(separator: " · ")
        Group {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading) {
                    Text("Allergies · \(blood)").font(.caption2.bold()).widgetAccentable()
                    Text(verbatim: allergies.isEmpty ? "–" : allergies).font(.headline).lineLimit(2)
                }
            case .accessoryInline:
                Text("Allergies: \(line)")
            case .accessoryCorner:
                Image(systemName: "cross.fill").font(.title3).widgetAccentable()
                    .widgetLabel { Text(verbatim: blood) }
            default:
                VStack(spacing: 0) {
                    Image(systemName: "cross.fill").font(.caption2).widgetAccentable()
                    Text(verbatim: blood).font(.headline)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Blood type")
                .accessibilityValue(Text(verbatim: SpokenCard.spokenBloodType(blood)))
            }
        }
        .containerBackground(.clear, for: .widget)
    }
}

@main
struct WatchComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmergencyCardWatch", provider: WatchProvider()) { WatchComplicationView(entry: $0) }
            .configurationDisplayName("Emergency card")
            .description("Show blood type and allergies.")
            .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}
