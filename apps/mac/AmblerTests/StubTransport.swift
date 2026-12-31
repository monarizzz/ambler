import APIClient
import Foundation
import HTTPTypes
import OpenAPIRuntime

@testable import Ambler

/// 通信の代わりに、決めた応答を返す
struct StubTransport: ClientTransport {
  let status: HTTPResponse.Status
  let body: String
  var sentBodies = SentBodies()

  func send(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String
  ) async throws -> (HTTPResponse, HTTPBody?) {
    if let body {
      await sentBodies.append(try await String(collecting: body, upTo: 10_000))
    }
    let response = HTTPResponse(status: status, headerFields: [.contentType: "application/json"])
    return (response, HTTPBody(self.body))
  }
}

/// 送ったリクエストの中身。テストで確かめるために残す
actor SentBodies {
  private(set) var values: [String] = []

  func append(_ value: String) {
    values.append(value)
  }
}

extension Client {
  /// 通信せずに、決めた応答を返すクライアント
  static func stub(
    status: HTTPResponse.Status, body: String, sentBodies: SentBodies = SentBodies()
  ) -> Client {
    Client(
      apiURL: URL(string: "http://localhost")!,
      transport: StubTransport(status: status, body: body, sentBodies: sentBodies)
    )
  }
}

extension LabelRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(status: HTTPResponse.Status, body: String) -> LabelRepository {
    LabelRepository(client: Client.stub(status: status, body: body))
  }
}

extension ActiveWorkRepository {
  /// 通信せずに、開始を送れたことにする Repository
  static func started(sentBodies: SentBodies = SentBodies()) -> ActiveWorkRepository {
    let body = """
      {
        "id": "00000000-0000-4000-8000-000000000001", "started_at": "2026-12-31T01:00:00.123Z",
        "label": null, "is_label_not_found": false
      }
      """
    return ActiveWorkRepository(
      client: Client.stub(status: .created, body: body, sentBodies: sentBodies))
  }

  /// 通信せずに、開始を送れなかったことにする Repository
  static let failing = ActiveWorkRepository(
    client: Client.stub(
      status: .unauthorized,
      body: #"{"error": {"code": "UNAUTHORIZED", "message": "認証が必要です", "fields": {}}}"#))
}
