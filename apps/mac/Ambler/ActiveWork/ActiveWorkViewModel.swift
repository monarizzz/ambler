import Foundation

/// 計測中の状態。ウィンドウとメニューバーで同じものを使うため、画面の外に 1 つだけ置く
@Observable
final class ActiveWorkViewModel {
  /// 計測中の記録。計測中でなければ nil
  private(set) var activeWork: ActiveWork?

  func start(label: Label?) {
    activeWork = ActiveWork(startedAt: Date(), label: label)
  }
}
