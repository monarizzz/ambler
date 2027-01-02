import Foundation

/// 計測中の記録
struct ActiveWork: Codable, Equatable {
  /// 作業記録にも同じ ID を使う。送り直しても 1 件しかできないように、アプリで作る
  let id: UUID
  var startedAt: Date
  var label: Label?
}
