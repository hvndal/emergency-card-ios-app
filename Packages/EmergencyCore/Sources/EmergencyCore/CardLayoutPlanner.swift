import Foundation

public enum CardBlockID: String, Sendable, CaseIterable {
    case numbers, allergies, bloodType, conditions, medications, contact, notes, donor
}

public enum BlockTier: Int, Sendable, Comparable {
    /// Never dropped: scaled down as a last resort.
    case critical = 0
    /// Dropped only when optional blocks are already gone.
    case important = 1
    /// First to go. Always still reachable through the QR card and the CR80 back.
    case optional = 2

    public static func < (a: BlockTier, b: BlockTier) -> Bool { a.rawValue < b.rawValue }
}

public struct CardBlock: Sendable, Equatable {
    public let id: CardBlockID
    public let height: Double
    public let tier: BlockTier
    public init(id: CardBlockID, height: Double, tier: BlockTier) {
        self.id = id; self.height = height; self.tier = tier
    }

    /// Default tiers for the lock-screen card. Allergies, blood type and local emergency numbers are
    /// what a responder needs in seconds, so they are never removed.
    public static func defaultTier(for id: CardBlockID) -> BlockTier {
        switch id {
        case .numbers, .allergies, .bloodType: .critical
        case .conditions, .contact: .important
        case .medications, .notes, .donor: .optional
        }
    }
}

public struct LayoutPlan: Sendable, Equatable {
    public let kept: [CardBlock]
    public let dropped: [CardBlockID]
    public let usedHeight: Double
    /// 1.0 when everything fits. Below 1.0 only critical blocks remain and they were uniformly shrunk.
    public let scale: Double
    /// True when even the shrunk critical blocks do not fit; the UI must warn and switch the clock style.
    public let overflows: Bool
}

public enum CardLayoutPlanner {
    public static let minimumScale = 0.78

    /// Explicit sacrifice order: what a responder needs least goes first. Critical blocks are not listed
    /// and are never dropped.
    public static let defaultDropOrder: [CardBlockID] = [.notes, .donor, .medications, .conditions, .contact]

    /// Pure fitting function. Heights are measured by the UI layer; this decides what survives.
    /// `minimumScale: 1` asks for an honest answer from a view that cannot shrink its blocks: what
    /// is left over is then reported as `overflows`.
    public static func plan(blocks: [CardBlock], available: Double, gap: Double = 16,
                            dropOrder: [CardBlockID] = defaultDropOrder,
                            minimumScale: Double = CardLayoutPlanner.minimumScale) -> LayoutPlan {
        var kept = blocks
        var dropped: [CardBlockID] = []

        func total(_ list: [CardBlock]) -> Double {
            list.reduce(0) { $0 + $1.height } + gap * Double(max(0, list.count - 1))
        }

        while total(kept) > available {
            guard let victimID = dropOrder.first(where: { id in
                kept.contains { $0.id == id && $0.tier != .critical }
            }), let index = kept.firstIndex(where: { $0.id == victimID })
            else { break }
            dropped.append(victimID)
            kept.remove(at: index)
        }

        let used = total(kept)
        if used <= available {
            return LayoutPlan(kept: kept, dropped: dropped, usedHeight: used, scale: 1, overflows: false)
        }
        // Only critical blocks remain: shrink uniformly, never below the legibility floor.
        let wanted = available / used
        let scale = max(minimumScale, wanted)
        return LayoutPlan(kept: kept, dropped: dropped, usedHeight: used * scale, scale: scale,
                          overflows: used * scale > available + 0.5)
    }
}
