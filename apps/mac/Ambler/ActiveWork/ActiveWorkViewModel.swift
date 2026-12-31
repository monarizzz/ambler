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

  /// 開始時刻を直す。計測を止めていないときと、終了時刻より後にしようとしたときは何もしない
  func updateStartedAt(_ startedAt: Date) {
    guard case .stopped(var activeWork, let endedAt) = status, startedAt <= endedAt else { return }
    activeWork.startedAt = startedAt
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// 終了時刻を直す。計測を止めていないときと、開始時刻より前にしようとしたときは何もしない
  func updateEndedAt(_ endedAt: Date) {
    guard case .stopped(let activeWork, _) = status, activeWork.startedAt <= endedAt else { return }
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// ラベルを直す。計測を止めていなければ何もしない
  func updateLabel(_ label: Label?) {
    guard case .stopped(var activeWork, let endedAt) = status else { return }
    activeWork.label = label
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// 入力を終えて計測前に戻す。計測を止めていなければ何もしない
  func submit() {
    guard case .stopped = status else { return }
    status = .notStarted
  }
}
