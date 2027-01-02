import Foundation
import Testing

@testable import Ambler

@MainActor
struct UnsentWorkRepositoryTests {
  private let started = UnsentWork(
    activeWork: ActiveWork(
      id: UUID(), startedAt: Date(timeIntervalSince1970: 1_798_678_800.123),
      label: Label(id: "1", name: "開発", color: "#3b82f6")),
    finish: nil
  )
  private var finished: UnsentWork {
    UnsentWork(
      activeWork: started.activeWork,
      finish: .init(endedAt: Date(timeIntervalSince1970: 1_798_682_400.456), title: "設計"))
  }

  @Test("送っている途中でアプリを閉じても、開き直すと同じ内容が残っている")
  func savesBeforeSending() async {
    let fileURL = URL.temporaryFile()
    let transport = StubTransport.activeWork()
    let repository = UnsentWorkRepository.stub(transport, fileURL: fileURL)
    await transport.hold("finishActiveWork")
    let sending = Task { await repository.send(finished) }
    await transport.waitUntilHeld()

    #expect(UnsentWorkRepository.stub(fileURL: fileURL).unsentWorks == [finished])

    await transport.release()
    await sending.value
  }

  @Test("届いたら、手元から消える")
  func removesAfterSent() async {
    let fileURL = URL.temporaryFile()
    let repository = UnsentWorkRepository.stub(fileURL: fileURL)

    await repository.send(finished)

    #expect(repository.status == .sent)
    #expect(UnsentWorkRepository.stub(fileURL: fileURL).unsentWorks.isEmpty)
  }

  @Test("送れなければ残し、開き直して送り直すと、同じ内容が届く")
  func resendsAfterReopen() async throws {
    let fileURL = URL.temporaryFile()
    let failing = StubTransport.activeWork(finish: [.unauthorized])
    let repository = UnsentWorkRepository.stub(failing, fileURL: fileURL)
    await repository.send(finished)
    #expect(repository.status == .waiting)

    let transport = StubTransport.activeWork()
    let reopened = UnsentWorkRepository.stub(transport, fileURL: fileURL)
    await reopened.sendAll()

    #expect(reopened.status == .sent)
    #expect(reopened.unsentWorks.isEmpty)
    let bodies = await [failing.sent, transport.sent].map { sent in
      sent.map { try? JSONDecoder().decode([String: String].self, from: Data($0.body.utf8)) }
    }
    #expect(bodies[0] == bodies[1])
  }

  @Test("開始を送っている間に終えると、開始のあとに終了を 1 回だけ送る")
  func sendsFinishAfterStart() async {
    let transport = StubTransport.activeWork()
    let repository = UnsentWorkRepository.stub(transport)
    await transport.hold("startActiveWork")
    let starting = Task { await repository.send(started) }
    await transport.waitUntilHeld()

    let finishing = Task { await repository.send(finished) }
    while repository.unsentWorks != [finished] { await Task.yield() }
    await transport.release()
    await starting.value
    await finishing.value

    #expect(await transport.sent.map(\.operationID) == ["startActiveWork", "finishActiveWork"])
    #expect(repository.unsentWorks.isEmpty)
  }

  @Test("送れない計測があっても、ほかの計測は送る")
  func sendsOthersAfterFailure() async {
    let transport = StubTransport.activeWork(
      start: [.started], finish: [.unauthorized, .unauthorized, .finished])
    let repository = UnsentWorkRepository.stub(transport)
    await repository.send(finished)
    let other = UnsentWork(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: nil), finish: nil)

    await repository.send(other)

    #expect(repository.unsentWorks == [finished])
    #expect(repository.status == .waiting)
  }

  @Test("残っている計測が無ければ、送り直しても何も送らない")
  func sendsNothingWhenEmpty() async {
    let transport = StubTransport.activeWork()
    let repository = UnsentWorkRepository.stub(transport)

    await repository.sendAll()

    #expect(await transport.sent.isEmpty)
    #expect(repository.status == .none)
  }

  @Test("手元のファイルが壊れていたら、よけておき、空から始める")
  func keepsBrokenFile() throws {
    let fileURL = URL.temporaryFile()
    try Data("{".utf8).write(to: fileURL)

    let repository = UnsentWorkRepository.stub(fileURL: fileURL)

    #expect(repository.unsentWorks.isEmpty)
    #expect(try Data(contentsOf: fileURL.appendingPathExtension("broken")) == Data("{".utf8))
  }
}
