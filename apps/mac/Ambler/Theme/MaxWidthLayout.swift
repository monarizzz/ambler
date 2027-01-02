import SwiftUI

/// 中身の幅に合わせ、上限を超えるときだけ縮める。`frame(maxWidth:)` は、中身が短くても上限まで広がる
struct MaxWidthLayout: Layout {
  let maxWidth: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let subview = subviews.first else { return .zero }
    let width = min(
      subview.sizeThatFits(.unspecified).width, maxWidth, proposal.width ?? .infinity)
    return subview.sizeThatFits(ProposedViewSize(width: width, height: proposal.height))
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
  }
}
