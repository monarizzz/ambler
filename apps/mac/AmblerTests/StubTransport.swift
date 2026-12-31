import APIClient
import Foundation
import HTTPTypes
import OpenAPIRuntime

@testable import Ambler

/// API が返す応答
nonisolated struct StubResponse {
  let status: HTTPResponse.Status
  let body: String

  static let unauthorized = StubResponse(
    status: .unauthorized,
    body: #"{"error": {"code": "UNAUTHORIZED", "message": "認証が必要です", "fields": {}}}"#)
}

/// 通信の代わりに、API の名前ごとに決めた応答を順に返す。最後の応答は、何度でも返す
actor StubTransport: ClientTransport {
  /// 送ったリクエスト
  struct Sent {
    let operationID: String
    let body: String
    let authorization: String?
  }

  private var responses: [String: [StubResponse]]
  private(set) var sent: [Sent] = []

  init(_ responses: [String: [StubResponse]]) {
    self.responses = responses
  }

  func send(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String
  ) async throws -> (HTTPResponse, HTTPBody?) {
    let sentBody = if let body { try await String(collecting: body, upTo: 10_000) } else { "" }
    sent.append(
      Sent(
        operationID: operationID, body: sentBody,
        authorization: request.headerFields[.authorization]))

    guard let response = responses[operationID]?.first else { throw NoResponseError() }
    if responses[operationID]!.count > 1 { responses[operationID]!.removeFirst() }
    return (
      HTTPResponse(status: response.status, headerFields: [.contentType: "application/json"]),
      HTTPBody(response.body)
    )
  }

  private struct NoResponseError: Error {}
}

extension Client {
  /// 通信せずに、決めた応答を返すクライアント
  static func stub(_ transport: StubTransport) -> Client {
    Client(apiURL: URL(string: "http://localhost")!, transport: transport)
  }
}

extension LabelRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(_ response: StubResponse) -> LabelRepository {
    LabelRepository(client: Client.stub(StubTransport(["listLabels": [response]])))
  }
}

nonisolated extension StubResponse {
  static let started = StubResponse(
    status: .created,
    body: """
      {
        "id": "00000000-0000-4000-8000-000000000001", "started_at": "2026-12-31T01:00:00.123Z",
        "label": null, "is_label_not_found": false
      }
      """)

  static let finished = StubResponse(
    status: .created,
    body: """
      {
        "id": "00000000-0000-4000-8000-000000000001", "title": null,
        "started_at": "2026-12-31T01:00:00.123Z", "ended_at": "2026-12-31T02:00:00.123Z",
        "created_at": "2026-12-31T02:00:00.123Z", "updated_at": "2026-12-31T02:00:00.123Z",
        "label": null, "is_label_not_found": false
      }
      """)

  static let notFound = StubResponse(
    status: .notFound,
    body: """
      {"error": {"code": "ACTIVE_WORK_NOT_FOUND", "message": "計測中の記録がありません", "fields": {}}}
      """)
}

nonisolated extension StubTransport {
  /// 計測の開始と終了に、決めた応答を返す
  static func activeWork(
    start: [StubResponse] = [.started], finish: [StubResponse] = [.finished]
  ) -> StubTransport {
    StubTransport(["startActiveWork": start, "finishActiveWork": finish])
  }
}

extension ActiveWorkRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(_ transport: StubTransport = .activeWork()) -> ActiveWorkRepository {
    ActiveWorkRepository(client: Client.stub(transport))
  }
}
