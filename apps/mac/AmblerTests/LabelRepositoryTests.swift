import APIClient
import Foundation
import HTTPTypes
import OpenAPIRuntime
import Testing

@testable import Ambler

struct LabelRepositoryTests {
  @Test("API から返ったラベルを、同じ順に受け取る")
  func getsLabels() async throws {
    let repository = makeRepository(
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
    let repository = makeRepository(
      status: .unauthorized,
      body: #"{"error": {"code": "UNAUTHORIZED", "message": "認証が必要です", "fields": {}}}"#)

    await #expect(throws: (any Error).self) {
      try await repository.getLabels()
    }
  }

  /// 通信せずに、決めた応答を返す Repository を作る
  private func makeRepository(status: HTTPResponse.Status, body: String) -> LabelRepository {
    let client = Client(
      serverURL: URL(string: "http://localhost")!,
      transport: StubTransport(status: status, body: body)
    )
    return LabelRepository(client: client)
  }
}

/// 通信の代わりに、決めた応答を返す
private struct StubTransport: ClientTransport {
  let status: HTTPResponse.Status
  let body: String

  func send(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String
  ) async throws -> (HTTPResponse, HTTPBody?) {
    let response = HTTPResponse(status: status, headerFields: [.contentType: "application/json"])
    return (response, HTTPBody(self.body))
  }
}
