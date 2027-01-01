import APIClient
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
  /// 計測中の記録があるかを確かめられなかったか
  private(set) var isResumeFailed = false
  /// 今の計測の開始を API に送れなかったか
  private(set) var isStartFailed = false
  /// 入力した内容を送っている途中か
  private(set) var isSubmitting = false
  /// 入力した内容を送れなかったか
  private(set) var isSubmitFailed = false
  /// 計測を捨てている途中か
  private(set) var isDiscarding = false
  /// 計測を捨てられなかったか
  private(set) var isDiscardFailed = false
  private let repository: ActiveWorkRepository
  /// 最後に始めた計測の、開始を送る処理
  private var startTask: Task<Void, any Error>?

  init(repository: ActiveWorkRepository = ActiveWorkRepository(client: Client.current())) {
    self.repository = repository
  }

  /// API に計測中の記録があれば、その続きから計測中にする。計測前でなければ何もしない
  func resume() async {
    guard status == .notStarted else { return }
    isResumeFailed = false

    do {
      let activeWork = try await repository.getActiveWork()
      // 確かめている間に始めていたら、始めた計測を優先する
      guard status == .notStarted, let activeWork else { return }
      status = .doing(activeWork)
      isStartFailed = false
    } catch {
      if status == .notStarted { isResumeFailed = true }
    }
  }

  /// 計測を始めて、API に送る。待たせないように先に計測中にし、送れなくても計測は続ける
  func start(label: Label?) async {
    let activeWork = ActiveWork(id: UUID(), startedAt: Date(), label: label)
    status = .doing(activeWork)
    isStartFailed = false
    isResumeFailed = false
    isDiscardFailed = false

    let task = Task { try await repository.startActiveWork(activeWork) }
    startTask = task
    do {
      try await task.value
    } catch {
      // 送っている間に次の計測を始めていたら、前の計測の失敗は出さない
      if currentId == activeWork.id { isStartFailed = true }
    }
  }

  /// 計測を止める。計測中でないときと、捨てている途中は何もしない
  func stop() {
    guard case .doing(let activeWork) = status, !isDiscarding else { return }
    status = .stopped(activeWork, endedAt: Date())
    isSubmitFailed = false
    isDiscardFailed = false
  }

  /// 開始時刻を直す。計測を止めていないときと、終了時刻以降にしようとしたときは何もしない
  func updateStartedAt(_ startedAt: Date) {
    guard case .stopped(var activeWork, let endedAt) = status, startedAt < endedAt else { return }
    activeWork.startedAt = startedAt
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// 終了時刻を直す。計測を止めていないときと、開始時刻以前にしようとしたときは何もしない
  func updateEndedAt(_ endedAt: Date) {
    guard case .stopped(let activeWork, _) = status, activeWork.startedAt < endedAt else { return }
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// ラベルを直す。計測を止めていなければ何もしない
  func updateLabel(_ label: Label?) {
    guard case .stopped(var activeWork, let endedAt) = status else { return }
    activeWork.label = label
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// 入力した内容を作業記録として送り、計測前に戻す。計測を止めていなければ何もしない。
  /// 送れなかったときは、記録を失わないように入力画面に残す
  func submit(title: String) async {
    guard case .stopped(let activeWork, let endedAt) = status, !isSubmitting, !isDiscarding
    else { return }
    isSubmitting = true
    isSubmitFailed = false
    isDiscardFailed = false
    defer { isSubmitting = false }

    do {
      try await repository.finishActiveWork(
        activeWork, endedAt: endedAt, title: title.isEmpty ? nil : title)
      status = .notStarted
    } catch {
      isSubmitFailed = true
    }
  }

  /// 計測を作業記録として残さずに捨て、計測前に戻す。計測前と、送っている途中は何もしない。
  /// 捨てられなかったときは、次に開いたときに復活しないように、今の画面に残す
  func discard() async {
    guard let currentId, !isSubmitting, !isDiscarding else { return }
    isDiscarding = true
    isDiscardFailed = false
    isSubmitFailed = false
    defer { isDiscarding = false }

    // 開始があとから届いて計測が残らないように、送り終えるのを待つ
    _ = await startTask?.result
    do {
      try await repository.deleteActiveWork(id: currentId)
      status = .notStarted
    } catch {
      isDiscardFailed = true
    }
  }

  /// 計測中か、止めて入力している計測の ID
  private var currentId: UUID? {
    switch status {
    case .notStarted: nil
    case .doing(let activeWork), .stopped(let activeWork, _): activeWork.id
    }
  }
}
