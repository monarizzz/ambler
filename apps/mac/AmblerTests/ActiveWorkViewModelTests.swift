import Foundation
import Testing

@testable import Ambler

@MainActor
struct ActiveWorkViewModelTests {
  private let label = Label(id: "1", name: "開発")

  @Test("最初は、計測前になっている")
  func isNotStartedAtFirst() {
    let viewModel = ActiveWorkViewModel()

    #expect(viewModel.status == .notStarted)
  }

  @Test("始めると、そのときの時刻を開始時刻にして計測中になる")
  func startsWithCurrentTime() throws {
    let viewModel = ActiveWorkViewModel()

    let before = Date()
    viewModel.start(label: nil)
    let after = Date()

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(before <= activeWork.startedAt && activeWork.startedAt <= after)
  }

  @Test("ラベルを選んで始めると、計測中の記録にそのラベルが付く")
  func setsLabelOnStart() throws {
    let viewModel = ActiveWorkViewModel()

    viewModel.start(label: label)

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(activeWork.label == label)
  }

  @Test("ラベルを選ばずに始めると、計測中の記録にラベルが付かない")
  func hasNoLabelWhenStartedWithoutLabel() throws {
    let viewModel = ActiveWorkViewModel()

    viewModel.start(label: nil)

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(activeWork.label == nil)
  }

  @Test("止めると、計測中の記録を残したまま、そのときの時刻が終了時刻になる")
  func keepsActiveWorkAndSetsEndedAtOnStop() throws {
    let viewModel = ActiveWorkViewModel()
    viewModel.start(label: label)
    let activeWork = try #require(doingActiveWork(viewModel))

    let before = Date()
    viewModel.stop()
    let after = Date()

    guard case .stopped(let stoppedWork, let endedAt) = viewModel.status else {
      Issue.record("止めた状態になっていない")
      return
    }
    #expect(stoppedWork == activeWork)
    #expect(before <= endedAt && endedAt <= after)
  }

  @Test("計測前に止めても、計測前のまま変わらない")
  func ignoresStopBeforeStart() {
    let viewModel = ActiveWorkViewModel()

    viewModel.stop()

    #expect(viewModel.status == .notStarted)
  }

  @Test("入力を終えると、計測前に戻る")
  func returnsToNotStartedOnSubmit() {
    let viewModel = ActiveWorkViewModel()
    viewModel.start(label: label)
    viewModel.stop()

    viewModel.submit()

    #expect(viewModel.status == .notStarted)
  }

  @Test("計測中に入力を終えようとしても、計測中のまま変わらない")
  func ignoresSubmitWhileDoing() {
    let viewModel = ActiveWorkViewModel()
    viewModel.start(label: label)
    let status = viewModel.status

    viewModel.submit()

    #expect(viewModel.status == status)
  }

  /// 計測中の記録を取り出す。計測中でなければ nil
  private func doingActiveWork(_ viewModel: ActiveWorkViewModel) -> ActiveWork? {
    guard case .doing(let activeWork) = viewModel.status else { return nil }
    return activeWork
  }
}
