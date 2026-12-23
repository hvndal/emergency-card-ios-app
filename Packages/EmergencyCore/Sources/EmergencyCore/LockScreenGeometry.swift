import Foundation

// MARK: - Geometry primitives (Double-based so the package stays UI-framework free)

public struct LayoutRect: Sendable, Equatable {
    public var x: Double, y: Double, width: Double, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public func intersects(_ other: LayoutRect) -> Bool {
        x < other.maxX && maxX > other.x && y < other.maxY && maxY > other.y
    }
}

/// How the iOS lock-screen clock is shown. The compact clock (iOS 27) moves into the top widget row,
/// so it takes much less vertical space. Treated as ONE top slot; exact metrics are unverified and
/// must be re-measured on a real device / the iOS 27 simulator before launch.
public enum ClockStyle: String, Sendable, CaseIterable {
    case standard, compact
}

public enum OccupiedKind: String, Sendable {
    case dynamicIsland, clock, widgetRow, notifications, bottomButtons
}

public struct OccupiedZone: Sendable, Equatable {
    public let kind: OccupiedKind
    public let rect: LayoutRect
}

/// Logical (point) screen sizes. Values come from public device specs and are approximations;
/// the planner works from proportions so a few points of error degrade gracefully.
/// The iPhone Air and fold entries are UNVERIFIED and are re-checked in `LockScreenProfileTests`.
public struct LockScreenProfile: Sendable, Hashable, Identifiable {
    public let id: String
    public let name: String
    public let width: Double
    public let height: Double
    public let pixelScale: Double

    public init(id: String, name: String, width: Double, height: Double, pixelScale: Double = 3) {
        self.id = id; self.name = name; self.width = width; self.height = height; self.pixelScale = pixelScale
    }

    public var pixelWidth: Int { Int((width * pixelScale).rounded()) }
    public var pixelHeight: Int { Int((height * pixelScale).rounded()) }
    public var aspectRatio: Double { width / height }

    public static let standard = LockScreenProfile(id: "standard", name: "iPhone 16 Pro", width: 402, height: 874)
    public static let pro = LockScreenProfile(id: "pro", name: "iPhone 16 Pro Max", width: 440, height: 956)
    public static let base = LockScreenProfile(id: "base", name: "iPhone 16", width: 393, height: 852)
    /// UNVERIFIED dimensions.
    public static let air = LockScreenProfile(id: "air", name: "iPhone Air", width: 420, height: 912)

    public static let all: [LockScreenProfile] = [.standard, .pro, .base, .air]

    /// Nearest profile by aspect ratio, so an export made on one device can be fitted to another.
    public static func nearest(toAspect aspect: Double) -> LockScreenProfile {
        all.min { abs($0.aspectRatio - aspect) < abs($1.aspectRatio - aspect) }!
    }
}

public struct SafeZone: Sendable, Equatable {
    public let profile: LockScreenProfile
    public let clock: ClockStyle
    public let notificationCount: Int
    public let widgetRow: Bool
    public let occupied: [OccupiedZone]
    /// Where card content may live without being covered by system UI.
    public let content: LayoutRect

    // Reference metrics, measured on the 402 x 874 design frame (Figma "Safe-zone simulator").
    static let horizontalMargin = 16.0
    static let islandBottom = 52.0
    static let standardClockBottom = 204.0
    static let compactClockBottom = 118.0
    static let widgetRowHeight = 84.0
    static let notificationRowHeight = 66.0
    static let notificationStackPadding = 18.0
    static let buttonsTopInset = 118.0      // distance from the bottom edge to the top of the buttons
    static let buttonsBottomInset = 40.0
    static let stackToButtonsGap = 16.0
    static let contentGap = 8.0

    public static func make(profile: LockScreenProfile,
                            clock: ClockStyle = .standard,
                            notifications: Int = 2,
                            widgetRow: Bool = false) -> SafeZone {
        let n = max(0, min(notifications, 6))
        let w = profile.width
        let inner = w - 2 * horizontalMargin

        var zones: [OccupiedZone] = []
        zones.append(OccupiedZone(kind: .dynamicIsland,
                                  rect: LayoutRect(x: (w - 142) / 2, y: 6, width: 142, height: islandBottom - 6)))

        let clockBottom = clock == .standard ? standardClockBottom : compactClockBottom
        zones.append(OccupiedZone(kind: .clock,
                                  rect: LayoutRect(x: horizontalMargin, y: islandBottom + 4, width: inner,
                                                   height: clockBottom - (islandBottom + 4))))

        var top = clockBottom
        if widgetRow {
            zones.append(OccupiedZone(kind: .widgetRow,
                                      rect: LayoutRect(x: horizontalMargin, y: top, width: inner, height: widgetRowHeight)))
            top += widgetRowHeight
        }

        let buttonsTop = profile.height - buttonsTopInset
        zones.append(OccupiedZone(kind: .bottomButtons,
                                  rect: LayoutRect(x: 30, y: buttonsTop, width: w - 60,
                                                   height: profile.height - buttonsBottomInset - buttonsTop)))

        var bottom = buttonsTop
        if n > 0 {
            let stackHeight = Double(n) * notificationRowHeight + notificationStackPadding
            let stackBottom = buttonsTop - stackToButtonsGap
            let stackTop = stackBottom - stackHeight
            zones.append(OccupiedZone(kind: .notifications,
                                      rect: LayoutRect(x: horizontalMargin, y: stackTop, width: inner, height: stackHeight)))
            bottom = stackTop
        }

        let contentTop = top + contentGap
        let contentBottom = bottom - contentGap
        let content = LayoutRect(x: 24, y: contentTop, width: w - 48, height: max(0, contentBottom - contentTop))
        return SafeZone(profile: profile, clock: clock, notificationCount: n, widgetRow: widgetRow,
                        occupied: zones, content: content)
    }

    /// Does any system UI overlap this rect?
    public func overlaps(_ rect: LayoutRect) -> [OccupiedKind] {
        occupied.filter { $0.rect.intersects(rect) }.map(\.kind)
    }
}
