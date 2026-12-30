import Foundation

/// 計測中の状態。ウィンドウとメニューバーで同じものを使うため、画面の外に 1 つだけ置く
@Observable
final class ActiveWorkViewModel {
  /// 計測を始めた時刻。計測前は nil
  private(set) var startedAt: Date?

  func start() {
    startedAt = Date()
  }
}
