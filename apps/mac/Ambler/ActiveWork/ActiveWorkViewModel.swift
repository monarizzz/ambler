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

  private(set) var status: Status {
    didSet { statusChangeCount += 1 }
  }
  /// 計測中の記録があるかを確かめられなかったか
  private(set) var isResumeFailed = false
  /// 計測を捨てている途中か
  private(set) var isDiscarding = false
  /// 計測を捨てられなかったか
  private(set) var isDiscardFailed = false
  /// 開始時刻が終了時刻より前でないので、送らなかったか
  private(set) var isTimeRangeInvalid = false
  /// 状態が変わった回数。返事を待っている間に、計測して計測前に戻ったことを見分ける
  private var statusChangeCount = 0
  private let repository: ActiveWorkRepository
  private let unsentWorkRepository: UnsentWorkRepository

  /// 開始が届いていない計測が手元に残っていれば、その続きから計測中にする
  init(
    repository: ActiveWorkRepository = ActiveWorkRepository(client: Client.current()),
    unsentWorkRepository: UnsentWorkRepository? = nil
  ) {
    let unsentWorkRepository =
      unsentWorkRepository ?? UnsentWorkRepository(activeWorkRepository: repository)
    self.repository = repository
    self.unsentWorkRepository = unsentWorkRepository

    let activeWork = unsentWorkRepository.unsentWorks.last { $0.finish == nil }?.activeWork
    status = activeWork.map(Status.doing) ?? .notStarted
  }

  /// 計測が届いたかどうか
  var sendStatus: UnsentWorkRepository.Status { unsentWorkRepository.status }

  /// 届いていない計測があれば送り直す
  func resend() async {
    await unsentWorkRepository.sendAll()
  }

  /// 届いたことの知らせを閉じる
  func dismissSent() {
    unsentWorkRepository.dismissSent()
  }

  /// API に計測中の記録があれば、その続きから計測中にする。計測前でなければ何もしない
  func resume() async {
    guard status == .notStarted else { return }
    isResumeFailed = false
    let countBefore = statusChangeCount
    // 終えたことが届いていない計測は、API では計測中のままなので除く
    let unsentIds = Set(unsentWorkRepository.unsentWorks.map(\.id))

    do {
      let activeWork = try await repository.getActiveWorks().first { !unsentIds.contains($0.id) }
      // 返事を待っている間に始めていたら、送り終えた計測が戻らないように、返事を使わない
      guard statusChangeCount == countBefore, let activeWork else { return }
      status = .doing(activeWork)
    } catch {
      if statusChangeCount == countBefore { isResumeFailed = true }
    }
  }

  /// 計測を始めて、API に送る。待たせないように先に計測中にし、送れなくても計測は続ける
  func start(label: Label?) async {
    let activeWork = ActiveWork(id: UUID(), startedAt: Date(), label: label)
    status = .doing(activeWork)
    isResumeFailed = false
    isDiscardFailed = false
    await unsentWorkRepository.send(UnsentWork(activeWork: activeWork, finish: nil))
  }

  /// 計測を止める。計測中でないときと、捨てている途中は何もしない
  func stop() {
    guard case .doing(let activeWork) = status, !isDiscarding else { return }
    status = .stopped(activeWork, endedAt: Date())
    isDiscardFailed = false
  }

  /// 開始時刻を直す。計測を止めていないときと、終了時刻以降にしようとしたときは何もしない
  func updateStartedAt(_ startedAt: Date) {
    guard case .stopped(var activeWork, let endedAt) = status, startedAt < endedAt else { return }
    activeWork.startedAt = startedAt
    status = .stopped(activeWork, endedAt: endedAt)
    isTimeRangeInvalid = false
  }

  /// 終了時刻を直す。計測を止めていないときと、開始時刻以前にしようとしたときは何もしない
  func updateEndedAt(_ endedAt: Date) {
    guard case .stopped(let activeWork, _) = status, activeWork.startedAt < endedAt else { return }
    status = .stopped(activeWork, endedAt: endedAt)
    isTimeRangeInvalid = false
  }

  /// ラベルを直す。計測を止めていなければ何もしない
  func updateLabel(_ label: Label?) {
    guard case .stopped(var activeWork, let endedAt) = status else { return }
    activeWork.label = label
    status = .stopped(activeWork, endedAt: endedAt)
  }

  /// 入力した内容を作業記録として送る。届くのを待たずに計測前に戻す。
  /// 計測を止めていないときと、捨てている途中は何もしない
  func submit(title: String) async {
    guard case .stopped(let activeWork, let endedAt) = status, !isDiscarding else { return }
    isDiscardFailed = false
    // 端末の時計がずれると、時刻を直さなくても前後が逆になる。送っても API に断られるので、入力画面で直してもらう
    guard activeWork.startedAt < endedAt else {
      isTimeRangeInvalid = true
      return
    }
    status = .notStarted
    let finish = UnsentWork.Finish(endedAt: endedAt, title: title.isEmpty ? nil : title)
    await unsentWorkRepository.send(UnsentWork(activeWork: activeWork, finish: finish))
  }

  /// 計測を作業記録として残さずに捨て、計測前に戻す。計測前は何もしない。
  /// 捨てられなかったときは、次に開いたときに復活しないように、今の画面に残す
  func discard() async {
    guard let currentId, !isDiscarding else { return }
    isDiscarding = true
    isDiscardFailed = false
    isTimeRangeInvalid = false

    // 開始があとから届いて計測が残らないように、送り終えるのを待ち、捨て終わるまで送らない
    await unsentWorkRepository.hold(id: currentId)
    do {
      try await repository.deleteActiveWork(id: currentId)
      unsentWorkRepository.removeHeld()
      status = .notStarted
      isDiscarding = false
    } catch {
      isDiscardFailed = true
      isDiscarding = false
      await unsentWorkRepository.releaseHeld()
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
