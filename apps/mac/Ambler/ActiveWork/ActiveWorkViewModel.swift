import Foundation

/// 計測の状態。ウィンドウとメニューバーで同じものを使うため、画面の外に 1 つだけ置く
@Observable
final class ActiveWorkViewModel {
  enum Status: Equatable {
    /// 計測前
    case notStarted
    /// 計測中
    case doing(ActiveWork)
    /// 計測を止めて、一言を書いている
    case stopped(ActiveWork, endedAt: Date)
  }

  private(set) var status: Status = .notStarted

  func start(label: Label?) {
    status = .doing(ActiveWork(startedAt: Date(), label: label))
  }

  /// 計測を止める。計測中でなければ何もしない
  func stop() {
    guard case .doing(let activeWork) = status else { return }
    status = .stopped(activeWork, endedAt: Date())
  }

  /// 入力を終えて計測前に戻す。計測を止めていなければ何もしない
  func submit() {
    guard case .stopped = status else { return }
    status = .notStarted
  }
}
