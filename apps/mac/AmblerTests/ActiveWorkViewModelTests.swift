import Foundation
import Testing

@testable import Ambler

@MainActor
struct ActiveWorkViewModelTests {
  private let label = Label(id: "1", name: "開発")

  @Test("最初は、計測前になっている")
  func isNotStartedAtFirst() {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    #expect(viewModel.status == .notStarted)
  }

  @Test("始めると、そのときの時刻を開始時刻にして計測中になる")
  func startsWithCurrentTime() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    let before = Date()
    await viewModel.start(label: nil)
    let after = Date()

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(before <= activeWork.startedAt && activeWork.startedAt <= after)
  }

  @Test("ラベルを選んで始めると、計測中の記録にそのラベルが付く")
  func setsLabelOnStart() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    await viewModel.start(label: label)

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(activeWork.label == label)
  }

  @Test("ラベルを選ばずに始めると、計測中の記録にラベルが付かない")
  func hasNoLabelWhenStartedWithoutLabel() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    await viewModel.start(label: nil)

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(activeWork.label == nil)
  }

  @Test("開いたときに計測中の記録があれば、その開始時刻から計測を続ける")
  func resumesActiveWork() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    await viewModel.resume()

    let activeWork = try #require(doingActiveWork(viewModel))
    #expect(activeWork.id == UUID(uuidString: "00000000-0000-4000-8000-000000000002"))
    #expect(activeWork.startedAt == Date(timeIntervalSince1970: 1_798_678_800.5))
  }

  @Test("開いたときに計測中の記録が無ければ、計測前のまま変わらない")
  func staysNotStartedWithoutActiveWorks() async {
    let viewModel = ActiveWorkViewModel(
      repository: .stub(.activeWork(list: [.noActiveWorks])))

    await viewModel.resume()

    #expect(viewModel.status == .notStarted)
    #expect(!viewModel.isResumeFailed)
  }

  @Test("計測中の記録を確かめられなければ失敗が分かり、読み込み直すと計測を続ける")
  func resumesAfterFailure() async {
    let viewModel = ActiveWorkViewModel(
      repository: .stub(.activeWork(list: [.unauthorized, .activeWorks])))

    await viewModel.resume()

    #expect(viewModel.status == .notStarted)
    #expect(viewModel.isResumeFailed)

    await viewModel.resume()

    #expect(doingActiveWork(viewModel) != nil)
    #expect(!viewModel.isResumeFailed)
  }

  @Test("計測中に確かめようとしても、今の計測のまま変わらない")
  func ignoresResumeWhileDoing() async {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    await viewModel.start(label: label)
    let status = viewModel.status

    await viewModel.resume()

    #expect(viewModel.status == status)
  }

  @Test("確かめている間に始めたら、始めた計測を続ける")
  func keepsStartedWorkWhileResuming() async throws {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))
    // 一覧の応答を、計測を始めるまで止めておく
    await transport.hold("listActiveWorks")
    let resuming = Task { await viewModel.resume() }
    await transport.waitUntilHeld()

    await viewModel.start(label: label)
    let status = viewModel.status
    await transport.release()
    await resuming.value

    #expect(viewModel.status == status)
  }

  @Test("止めると、計測中の記録を残したまま、そのときの時刻が終了時刻になる")
  func keepsActiveWorkAndSetsEndedAtOnStop() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    await viewModel.start(label: label)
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
    let viewModel = ActiveWorkViewModel(repository: .stub())

    viewModel.stop()

    #expect(viewModel.status == .notStarted)
  }

  @Test("入力を終えると、計測前に戻る")
  func returnsToNotStartedOnSubmit() async {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    await viewModel.start(label: label)
    viewModel.stop()

    await viewModel.submit(title: "")

    #expect(viewModel.status == .notStarted)
  }

  @Test("計測中に入力を終えようとしても、計測中のまま変わらない")
  func ignoresSubmitWhileDoing() async {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    await viewModel.start(label: label)
    let status = viewModel.status

    await viewModel.submit(title: "")

    #expect(viewModel.status == status)
  }

  @Test("止めたあとに開始時刻を直すと、開始時刻だけが変わる")
  func updatesStartedAt() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    let (activeWork, endedAt) = try await stop(viewModel)
    let startedAt = activeWork.startedAt.addingTimeInterval(-600)

    viewModel.updateStartedAt(startedAt)

    let expected = ActiveWork(id: activeWork.id, startedAt: startedAt, label: label)
    #expect(viewModel.status == .stopped(expected, endedAt: endedAt))
  }

  @Test("止めたあとに終了時刻を直すと、終了時刻だけが変わる")
  func updatesEndedAt() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    let (activeWork, endedAt) = try await stop(viewModel)
    let newEndedAt = endedAt.addingTimeInterval(600)

    viewModel.updateEndedAt(newEndedAt)

    #expect(viewModel.status == .stopped(activeWork, endedAt: newEndedAt))
  }

  @Test("止めたあとにラベルを直すと、ラベルだけが変わる", arguments: [Label(id: "2", name: "勉強"), nil])
  func updatesLabel(newLabel: Label?) async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    let (activeWork, endedAt) = try await stop(viewModel)

    viewModel.updateLabel(newLabel)

    let expected = ActiveWork(id: activeWork.id, startedAt: activeWork.startedAt, label: newLabel)
    #expect(viewModel.status == .stopped(expected, endedAt: endedAt))
  }

  @Test("開始時刻を終了時刻より後にしようとしても、変わらない")
  func ignoresStartedAtAfterEndedAt() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    let (activeWork, endedAt) = try await stop(viewModel)

    viewModel.updateStartedAt(endedAt.addingTimeInterval(1))

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
  }

  @Test("終了時刻を開始時刻より前にしようとしても、変わらない")
  func ignoresEndedAtBeforeStartedAt() async throws {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    let (activeWork, endedAt) = try await stop(viewModel)

    viewModel.updateEndedAt(activeWork.startedAt.addingTimeInterval(-1))

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
  }

  @Test("計測中に時刻とラベルを直そうとしても、変わらない")
  func ignoresUpdatesWhileDoing() async {
    let viewModel = ActiveWorkViewModel(repository: .stub())
    await viewModel.start(label: label)
    let status = viewModel.status

    viewModel.updateStartedAt(.distantPast)
    viewModel.updateEndedAt(.distantFuture)
    viewModel.updateLabel(nil)

    #expect(viewModel.status == status)
  }

  @Test("始めた計測を送れると、失敗にならない")
  func isNotFailedWhenSent() async {
    let viewModel = ActiveWorkViewModel(repository: .stub())

    await viewModel.start(label: label)

    #expect(!viewModel.isStartFailed)
  }

  @Test("始めた計測を送れなくても、計測は続き、失敗したことが分かる")
  func keepsDoingWhenNotSent() async {
    let viewModel = ActiveWorkViewModel(repository: .stub(.activeWork(start: [.unauthorized])))

    await viewModel.start(label: label)

    #expect(doingActiveWork(viewModel)?.label == label)
    #expect(viewModel.isStartFailed)
  }

  @Test("一言が空なら、一言なしで送る", arguments: [("", nil), ("設計", "設計")] as [(String, String?)])
  func sendsTitle(title: String, expected: String?) async throws {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))
    _ = try await stop(viewModel)

    await viewModel.submit(title: title)

    let sent = try #require(await transport.sent.last)
    let json = try JSONDecoder().decode([String: String].self, from: Data(sent.body.utf8))
    #expect(json["title"] == expected)
  }

  @Test("送れなければ、入力した内容を残し、送り直すと計測前に戻る")
  func keepsStoppedUntilSent() async throws {
    let viewModel = ActiveWorkViewModel(
      repository: .stub(.activeWork(finish: [.unauthorized, .finished])))
    let (activeWork, endedAt) = try await stop(viewModel)

    await viewModel.submit(title: "設計")

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
    #expect(viewModel.isSubmitFailed)

    await viewModel.submit(title: "設計")

    #expect(viewModel.status == .notStarted)
    #expect(!viewModel.isSubmitFailed)
  }

  @Test("計測中に捨てると、作業記録として送らずに計測前に戻る")
  func discardsWhileDoing() async {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))
    await viewModel.start(label: label)

    await viewModel.discard()

    #expect(viewModel.status == .notStarted)
    #expect(await transport.sent.map(\.operationID) == ["startActiveWork", "deleteActiveWork"])
  }

  @Test("止めたあとに捨てると、作業記録として送らずに計測前に戻る")
  func discardsAfterStop() async throws {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))
    _ = try await stop(viewModel)

    await viewModel.discard()

    #expect(viewModel.status == .notStarted)
    #expect(await transport.sent.map(\.operationID) == ["startActiveWork", "deleteActiveWork"])
  }

  @Test("捨てられなければ今の計測を残して失敗が分かり、もう一度捨てると計測前に戻る")
  func keepsStatusUntilDiscarded() async throws {
    let viewModel = ActiveWorkViewModel(
      repository: .stub(.activeWork(delete: [.unauthorized, .deleted])))
    let (activeWork, endedAt) = try await stop(viewModel)

    await viewModel.discard()

    #expect(viewModel.status == .stopped(activeWork, endedAt: endedAt))
    #expect(viewModel.isDiscardFailed)

    await viewModel.discard()

    #expect(viewModel.status == .notStarted)
    #expect(!viewModel.isDiscardFailed)
  }

  @Test("計測前に捨てようとしても、何も送らない")
  func ignoresDiscardBeforeStart() async {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))

    await viewModel.discard()

    #expect(viewModel.status == .notStarted)
    #expect(await transport.sent.isEmpty)
  }

  @Test("開始を送っている間に捨てると、送り終えてから捨てる。その間は止められない")
  func waitsForStartBeforeDiscard() async throws {
    let transport = StubTransport.activeWork()
    let viewModel = ActiveWorkViewModel(repository: .stub(transport))
    await transport.hold("startActiveWork")
    let starting = Task { await viewModel.start(label: label) }
    await transport.waitUntilHeld()

    let discarding = Task { await viewModel.discard() }
    while !viewModel.isDiscarding { await Task.yield() }
    viewModel.stop()
    // 待たずに送っていれば、この間に届く
    try await Task.sleep(for: .milliseconds(100))

    #expect(doingActiveWork(viewModel) != nil)
    #expect(await transport.sent.map(\.operationID) == ["startActiveWork"])

    await transport.release()
    await starting.value
    await discarding.value

    #expect(viewModel.status == .notStarted)
    #expect(await transport.sent.map(\.operationID) == ["startActiveWork", "deleteActiveWork"])
  }

  /// ラベルを付けて始めてから止め、止めた記録と終了時刻を返す
  private func stop(_ viewModel: ActiveWorkViewModel) async throws -> (ActiveWork, endedAt: Date) {
    await viewModel.start(label: label)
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
