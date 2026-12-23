import SwiftUI
import Synchronization
import EmergencyCore

/// Marks a subview as a card block so `PlannedStack` can measure and plan it.
struct CardBlockKey: LayoutValueKey {
    static let defaultValue: CardBlockID? = nil
}

extension View {
    func cardBlock(_ id: CardBlockID) -> some View { layoutValue(key: CardBlockKey.self, value: id) }
}

/// Hands the layout's decision to code that renders the card off screen, where an async callback
/// would arrive too late.
final class PlanRecorder: Sendable {
    private let stored = Mutex<LayoutPlan?>(nil)
    var plan: LayoutPlan? { stored.withLock { $0 } }
    func record(_ plan: LayoutPlan) { stored.withLock { $0 = plan } }
}

/// A vertical stack that measures every block, asks the (tested) `CardLayoutPlanner` which ones fit
/// inside the safe zone, and places only those. Dropped blocks are moved far outside the bounds, so
/// the caller must clip the stack. Works identically in the live preview and in `ImageRenderer`
/// exports because it needs no preference keys or second render pass.
///
/// It can't shrink its blocks. The caller offers it at several sizes inside `ViewThatFits`, which asks
/// for the ideal height: what the blocks up to `mustKeep` need. If even the smallest size is too tall,
/// `overflows` is reported so the UI can say so instead of silently clipping allergies.
struct PlannedStack: Layout {
    var gap: CGFloat = 16
    /// Blocks of this tier and above decide whether this size fits.
    var mustKeep: BlockTier = .critical
    var recorder: PlanRecorder?
    var onPlan: (@MainActor @Sendable (LayoutPlan) -> Void)?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        if let height = proposal.height { return CGSize(width: width, height: height) }
        let heights = subviews
            .filter { view in view[CardBlockKey.self].map { CardBlock.defaultTier(for: $0) <= mustKeep } ?? false }
            .map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return CGSize(width: width, height: heights.reduce(0, +) + gap * CGFloat(max(0, heights.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var blocks: [CardBlock] = []
        var byID: [CardBlockID: LayoutSubview] = [:]
        let widthProposal = ProposedViewSize(width: bounds.width, height: nil)
        for subview in subviews {
            guard let id = subview[CardBlockKey.self] else { continue }
            let height = subview.sizeThatFits(widthProposal).height
            blocks.append(CardBlock(id: id, height: height, tier: CardBlock.defaultTier(for: id)))
            byID[id] = subview
        }

        let plan = CardLayoutPlanner.plan(blocks: blocks, available: bounds.height, gap: gap, minimumScale: 1)

        var y = bounds.minY
        for block in plan.kept {
            guard let subview = byID[block.id] else { continue }
            subview.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading, proposal: widthProposal)
            y += block.height + gap
        }
        for id in plan.dropped {
            byID[id]?.place(at: CGPoint(x: bounds.minX, y: bounds.maxY + 10_000), anchor: .topLeading, proposal: widthProposal)
        }
        recorder?.record(plan)
        if let onPlan {
            Task { @MainActor in onPlan(plan) }
        }
    }
}
