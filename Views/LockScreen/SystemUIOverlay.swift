import SwiftUI
import EmergencyCore

/// Simulated iOS lock-screen furniture, drawn over the canvas in the editor. Never exported.
/// Shapes approximate the real UI so you can see what will cover the card; exact metrics are
/// unverified and live in `SafeZone`.
struct SystemUIOverlay: View {
    let zone: SafeZone
    var showsFurniture = true
    var showsZoneTints = false
    var dimmed = false
    var onLightBackground = false

    private var tint: Color { onLightBackground && !dimmed ? .black : .white }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if showsFurniture {
                ForEach(Array(zone.occupied.enumerated()), id: \.offset) { _, occupied in
                    shape(for: occupied)
                }
            }
            if showsZoneTints {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.green, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .frame(width: zone.content.width, height: zone.content.height)
                    .offset(x: zone.content.x, y: zone.content.y)
            }
            if dimmed {
                // Always-On Display dims and desaturates the wallpaper; this is an approximation.
                Color.black.opacity(0.55).blendMode(.multiply)
            }
        }
        .frame(width: zone.profile.width, height: zone.profile.height, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func shape(for occupied: OccupiedZone) -> some View {
        let r = occupied.rect
        switch occupied.kind {
        case .dynamicIsland:
            Capsule().fill(Color.black).frame(width: r.width, height: r.height).offset(x: r.x, y: r.y)
        case .clock:
            Text(verbatim: "9:41")
                .font(.system(size: zone.clock == .standard ? 84 : 20, weight: .light))
                .foregroundStyle(tint.opacity(0.4))
                .frame(width: r.width, height: r.height)
                .offset(x: r.x, y: r.y)
        case .widgetRow:
            RoundedRectangle(cornerRadius: 22).fill(tint.opacity(0.1)).frame(width: r.width, height: r.height - 8).offset(x: r.x, y: r.y)
        case .notifications:
            VStack(spacing: 6) {
                ForEach(0..<zone.notificationCount, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 20).fill(tint.opacity(0.12)).frame(height: 60)
                }
            }
            .padding(.horizontal, 6).padding(.top, 8)
            .frame(width: r.width, height: r.height, alignment: .top)
            .offset(x: r.x, y: r.y)
        case .bottomButtons:
            HStack {
                Circle().fill(tint.opacity(0.12)).frame(width: 50, height: 50)
                Spacer()
                Circle().fill(tint.opacity(0.12)).frame(width: 50, height: 50)
            }
            .frame(width: r.width, height: r.height).offset(x: r.x, y: r.y)
        }
    }
}
