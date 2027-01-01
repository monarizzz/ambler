import Foundation
import Testing

@testable import Ambler

struct ActiveWorkRepositoryTests {
  private let activeWork = ActiveWork(
    id: UUID(uuidString: "ABCDEF00-0000-4000-8000-000000000001")!,
    startedAt: Date(timeIntervalSince1970: 1_798_678_800.5),
    label: Label(id: "1", name: "開発")
  )
  private let endedAt = Date(timeIntervalSince1970: 1_798_682_400.5)

  @Test("取得: 計測中の記録がいくつかあれば、開始が最も新しいものを返す")
  func getsLatestActiveWork() async throws {
    let activeWork = try await ActiveWorkRepository.stub().getActiveWork()

    #expect(
      activeWork
        == ActiveWork(
          id: UUID(uuidString: "00000000-0000-4000-8000-000000000002")!,
          startedAt: Date(timeIntervalSince1970: 1_798_678_800.5),
          label: Label(id: "1", name: "開発")
        ))
  }

  @Test("取得: ラベルの無い計測中の記録は、ラベルなしで返す")
  func getsActiveWorkWithoutLabel() async throws {
    let response = StubResponse(
      status: .ok,
      body: """
        [{
          "id": "00000000-0000-4000-8000-000000000001", "started_at": "2026-12-31T01:00:00.500Z",
          "label": null
        }]
        """)

    let activeWork = try await ActiveWorkRepository.stub(.activeWork(list: [response]))
      .getActiveWork()

    #expect(try #require(activeWork).label == nil)
  }

  @Test("取得: 計測中の記録が無ければ、nil を返す")
  func getsNilWithoutActiveWorks() async throws {
    let repository = ActiveWorkRepository.stub(.activeWork(list: [.noActiveWorks]))

    #expect(try await repository.getActiveWork() == nil)
  }

  @Test("開始: ID・開始時刻・ラベルを送る")
  func sendsStart() async throws {
    let transport = StubTransport.activeWork()

    try await ActiveWorkRepository.stub(transport).startActiveWork(activeWork)

    #expect(
      try await sentJSON(transport) == [
        "id": "abcdef00-0000-4000-8000-000000000001",
        "started_at": "2026-12-31T01:00:00.500Z",
        "label_id": "1",
      ])
  }

  @Test("開始: ラベルが無ければ、ラベルを送らない")
  func omitsLabelOnStart() async throws {
    let transport = StubTransport.activeWork()
    var activeWork = activeWork
    activeWork.label = nil

    try await ActiveWorkRepository.stub(transport).startActiveWork(activeWork)

    #expect(try await sentJSON(transport)["label_id"] == nil)
  }

  @Test("開始: API が 401 を返すと、エラーになる")
  func throwsOnUnauthorizedStart() async {
    let repository = ActiveWorkRepository.stub(.activeWork(start: [.unauthorized]))

    await #expect(throws: ActiveWorkRepositoryError.startFailed) {
      try await repository.startActiveWork(activeWork)
    }
  }

  @Test("終了: 一言・時刻・ラベルを送る")
  func sendsFinish() async throws {
    let transport = StubTransport.activeWork()

    try await ActiveWorkRepository.stub(transport)
      .finishActiveWork(activeWork, endedAt: endedAt, title: "設計")

    #expect(
      try await sentJSON(transport) == [
        "title": "設計",
        "started_at": "2026-12-31T01:00:00.500Z",
        "ended_at": "2026-12-31T02:00:00.500Z",
        "label_id": "1",
      ])
  }

  @Test("終了: 開始が届いていなければ、開始を送ってから終了を送り直す")
  func sendsStartWhenNotFound() async throws {
    let transport = StubTransport.activeWork(finish: [.notFound, .finished])

    try await ActiveWorkRepository.stub(transport)
      .finishActiveWork(activeWork, endedAt: endedAt, title: nil)

    let operationIDs = await transport.sent.map(\.operationID)
    #expect(operationIDs == ["finishActiveWork", "startActiveWork", "finishActiveWork"])
  }

  @Test("終了: API が 401 を返すと、エラーになる")
  func throwsOnUnauthorizedFinish() async {
    let repository = ActiveWorkRepository.stub(.activeWork(finish: [.unauthorized]))

    await #expect(throws: ActiveWorkRepositoryError.finishFailed) {
      try await repository.finishActiveWork(activeWork, endedAt: endedAt, title: nil)
    }
  }

  @Test("破棄: 計測の ID を指定して消す")
  func sendsDelete() async throws {
    let transport = StubTransport.activeWork()

    try await ActiveWorkRepository.stub(transport).deleteActiveWork(id: activeWork.id)

    let sent = try #require(await transport.sent.first)
    #expect(sent.operationID == "deleteActiveWork")
    #expect(sent.path == "/api/active-work/abcdef00-0000-4000-8000-000000000001")
  }

  @Test("破棄: API にもう無ければ、捨てたのと同じに扱う")
  func ignoresNotFoundOnDelete() async throws {
    let repository = ActiveWorkRepository.stub(.activeWork(delete: [.notFound]))

    try await repository.deleteActiveWork(id: activeWork.id)
  }

  @Test("破棄: API が 401 を返すと、エラーになる")
  func throwsOnUnauthorizedDelete() async {
    let repository = ActiveWorkRepository.stub(.activeWork(delete: [.unauthorized]))

    await #expect(throws: ActiveWorkRepositoryError.deleteFailed) {
      try await repository.deleteActiveWork(id: activeWork.id)
    }
  }

  /// 最初に送ったリクエストの中身を取り出す
  private func sentJSON(_ transport: StubTransport) async throws -> [String: String] {
    let sent = try #require(await transport.sent.first)
    return try JSONDecoder().decode([String: String].self, from: Data(sent.body.utf8))
  }
}
