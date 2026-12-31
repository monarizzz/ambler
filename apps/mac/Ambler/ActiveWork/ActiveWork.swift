import Foundation

/// 計測中の記録
struct ActiveWork: Equatable {
  var startedAt: Date
  var label: Label?
}
