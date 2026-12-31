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

  @Test("止めたあとに開始時刻を直すと、開始時刻だけが変わる")
  func updatesStartedAt() throws {
    let viewModel = ActiveWorkViewModel()
    let (activeWork, endedAt) = try stop(viewModel)
    let startedAt = activeWork.startedAt.addingTimeInterval(-600)

    viewModel.updateStartedAt(startedAt)

    let expected = ActiveWork(startedAt: startedAt, label: label)
    #expect(viewModel.status == .stopped(expected, endedAt: endedAt))
  }

  @Test("止めたあとに終了時刻を直すと、終了時刻だけが変わる")
  func updatesEndedAt() throws {
    let viewModel = ActiveWorkViewModel()
    let (activeWork, endedAt) = try stop(viewModel)
    let newEndedAt = endedAt.addingTimeInterval(600)

    viewModel.updateEndedAt(newEndedAt)

    #expect(viewModel.status == .stopped(activeWork, endedAt: newEndedAt))
  }

  @Test("止めたあとにラベルを直すと、ラベルだけが変わる", arguments: [Label(id: "2", name: "勉強"), nil])
  func updatesLabel(newLabel: Label?) throws {
    let viewModel = ActiveWorkViewModel()
    let (activeWork, endedAt) = try stop(viewModel)

    viewModel.updateLabel(newLabel)

    let expected = ActiveWork(startedAt: activeWork.startedAt, label: newLabel)
    #expect(viewModel.status == .stopped(expected, endedAt: endedAt))
  }

  @Test("開始時刻を終了時刻より後にしようとしても、変わらない")
  func ignoresStartedAtAfterEndedAt() throws {
    let viewModel = ActiveWorkViewModel()
    let (activeWork, endedAt) = try stop(viewModel)

    viewModel.updateStartedAt(endedAt.addingTimeInterval(1))

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
  }

  @Test("終了時刻を開始時刻より前にしようとしても、変わらない")
  func ignoresEndedAtBeforeStartedAt() throws {
    let viewModel = ActiveWorkViewModel()
    let (activeWork, endedAt) = try stop(viewModel)

    viewModel.updateEndedAt(activeWork.startedAt.addingTimeInterval(-1))

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
  }

  @Test("計測中に時刻とラベルを直そうとしても、変わらない")
  func ignoresUpdatesWhileDoing() {
    let viewModel = ActiveWorkViewModel()
    viewModel.start(label: label)
    let status = viewModel.status

    viewModel.updateStartedAt(.distantPast)
    viewModel.updateEndedAt(.distantFuture)
    viewModel.updateLabel(nil)

    #expect(viewModel.status == status)
  }

  /// ラベルを付けて始めてから止め、止めた記録と終了時刻を返す
  private func stop(_ viewModel: ActiveWorkViewModel) throws -> (ActiveWork, endedAt: Date) {
    viewModel.start(label: label)
    let activeWork = try #require(doingActiveWork(viewModel))
    viewModel.stop()
    guard case .stopped(_, let endedAt) = viewModel.status else {
      throw NotStoppedError()
    }
    return (activeWork, endedAt)
  }

  private struct NotStoppedError: Error {}

  /// 計測中の記録を取り出す。計測中でなければ nil
  private func doingActiveWork(_ viewModel: ActiveWorkViewModel) -> ActiveWork? {
    guard case .doing(let activeWork) = viewModel.status else { return nil }
    return activeWork
  }
}
