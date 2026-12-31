import Testing

@testable import Ambler

struct LabelRepositoryTests {
  @Test("API から返ったラベルを、同じ順に受け取る")
  func getsLabels() async throws {
    let repository = LabelRepository.stub(
      status: .ok,
      body: """
        [
          {"id": "1", "name": "開発", "color": "#8a6a2b"},
          {"id": "2", "name": "勉強", "color": "#3d5a8a"}
        ]
        """)

    let labels = try await repository.getLabels()

    #expect(labels == [Label(id: "1", name: "開発"), Label(id: "2", name: "勉強")])
  }

  @Test("API が 401 を返すと、エラーになる")
  func throwsOnUnauthorized() async {
    let repository = LabelRepository.stub(
      status: .unauthorized,
      body: #"{"error": {"code": "UNAUTHORIZED", "message": "認証が必要です", "fields": {}}}"#)

    await #expect(throws: (any Error).self) {
      try await repository.getLabels()
    }
  }
}
