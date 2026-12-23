import Foundation

/// "Is this still right?" every six months. A stale allergy list is worse than none.
public enum FreshnessPolicy {
    public static let months = 6

    public static func dueDate(after anchor: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: months, to: anchor) ?? anchor.addingTimeInterval(182 * 86_400)
    }

    public static func isDue(anchor: Date, now: Date, calendar: Calendar = .current) -> Bool {
        now >= dueDate(after: anchor, calendar: calendar)
    }
}
