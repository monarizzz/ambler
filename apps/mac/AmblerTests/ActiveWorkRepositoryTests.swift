import Foundation
import Testing

@testable import Ambler

struct ActiveWorkRepositoryTests {
  private let id = UUID(uuidString: "ABCDEF00-0000-4000-8000-000000000001")!
  private let startedAt = Date(timeIntervalSince1970: 1_798_678_800.5)

  @Test("ID・開始時刻・ラベルを送る")
  func sendsActiveWork() async throws {
    let sentBodies = SentBodies()
    let activeWork = ActiveWork(id: id, startedAt: startedAt, label: Label(id: "1", name: "開発"))

    try await ActiveWorkRepository.started(sentBodies: sentBodies).startActiveWork(activeWork)

    let sent = try await sentJSON(sentBodies)
    #expect(
      sent == [
        "id": "abcdef00-0000-4000-8000-000000000001",
        "started_at": "2026-12-31T01:00:00.500Z",
        "label_id": "1",
      ])
  }

  @Test("ラベルが無ければ、ラベルを送らない")
  func omitsLabel() async throws {
    let sentBodies = SentBodies()
    let activeWork = ActiveWork(id: id, startedAt: startedAt, label: nil)

    try await ActiveWorkRepository.started(sentBodies: sentBodies).startActiveWork(activeWork)

    #expect(try await sentJSON(sentBodies)["label_id"] == nil)
  }

  @Test("API が 401 を返すと、エラーになる")
  func throwsOnUnauthorized() async {
    let activeWork = ActiveWork(id: id, startedAt: startedAt, label: nil)

    await #expect(throws: ActiveWorkRepositoryError.startFailed) {
      try await ActiveWorkRepository.failing.startActiveWork(activeWork)
    }
  }

  /// 送ったリクエストの中身を取り出す
  private func sentJSON(_ sentBodies: SentBodies) async throws -> [String: String] {
    let body = try #require(await sentBodies.values.first)
    return try JSONDecoder().decode([String: String].self, from: Data(body.utf8))
  }
}
