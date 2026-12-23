import SwiftUI
import EmergencyCore

/// Marks a subview as a card block so `PlannedStack` can measure and plan it.
struct CardBlockKey: LayoutValueKey {
    static let defaultValue: CardBlockID? = nil
}

extension View {
    func cardBlock(_ id: CardBlockID) -> some View { layoutValue(key: CardBlockKey.self, value: id) }
}

/// A vertical stack that measures every block, asks the (tested) `CardLayoutPlanner` which ones fit
/// inside the safe zone, and places only those. Dropped blocks are moved far outside the bounds, so
/// the caller must clip the stack. Works identically in the live preview and in `ImageRenderer`
/// exports because it needs no preference keys or second render pass.
///
/// Known limit: the planner can also compute a uniform shrink `scale` for critical blocks, but a SwiftUI
/// `Layout` cannot scale its children. When only critical blocks remain and they still do not fit, this
/// stack tightens the gaps and reports `overflows` so the UI can tell the user to pick the compact clock
/// or remove entries, instead of silently clipping allergies.
struct PlannedStack: Layout {
    var gap: CGFloat = 16
    var onPlan: (@MainActor @Sendable (LayoutPlan) -> Void)?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 600))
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

        let plan = CardLayoutPlanner.plan(blocks: blocks, available: bounds.height, gap: gap)
        let effectiveGap = plan.scale < 1 ? gap * plan.scale : gap

        var y = bounds.minY
        for block in plan.kept {
            guard let subview = byID[block.id] else { continue }
            subview.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading, proposal: widthProposal)
            y += block.height + effectiveGap
        }
        for id in plan.dropped {
            byID[id]?.place(at: CGPoint(x: bounds.minX, y: bounds.maxY + 10_000), anchor: .topLeading, proposal: widthProposal)
        }
        if let onPlan {
            Task { @MainActor in onPlan(plan) }
        }
    }
}
