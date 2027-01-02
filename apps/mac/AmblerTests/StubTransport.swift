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
    let path: String?
    let body: String
    let authorization: String?
  }

  private var responses: [String: [StubResponse]]
  private(set) var sent: [Sent] = []

  /// 応答を止めておく API の名前
  private var heldOperationID: String?
  /// 止めている応答
  private var heldResponse: CheckedContinuation<Void, Never>?
  /// 応答が止まるのを待っている処理
  private var heldWaiter: CheckedContinuation<Void, Never>?

  init(_ responses: [String: [StubResponse]]) {
    self.responses = responses
  }

  /// この API の次の応答を、`release` を呼ぶまで止める
  func hold(_ operationID: String) {
    heldOperationID = operationID
  }

  /// `hold` で指定した API が呼ばれ、応答が止まるまで待つ
  func waitUntilHeld() async {
    guard heldResponse == nil else { return }
    await withCheckedContinuation { heldWaiter = $0 }
  }

  /// 止めていた応答を返す
  func release() {
    heldResponse?.resume()
    heldResponse = nil
  }

  func send(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String
  ) async throws -> (HTTPResponse, HTTPBody?) {
    let sentBody = if let body { try await String(collecting: body, upTo: 10_000) } else { "" }
    sent.append(
      Sent(
        operationID: operationID, path: request.path, body: sentBody,
        authorization: request.headerFields[.authorization]))

    if operationID == heldOperationID {
      heldOperationID = nil
      await withCheckedContinuation {
        heldResponse = $0
        heldWaiter?.resume()
        heldWaiter = nil
      }
    }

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
  /// 計測中の記録が 2 件。開始が新しい順
  static let activeWorks = StubResponse(
    status: .ok,
    body: """
      [
        {
          "id": "00000000-0000-4000-8000-000000000002", "started_at": "2026-12-31T01:00:00.500Z",
          "label": {"id": "1", "name": "開発", "color": "#3b82f6"}
        },
        {
          "id": "00000000-0000-4000-8000-000000000001", "started_at": "2026-12-31T00:00:00.500Z",
          "label": null
        }
      ]
      """)

  /// 時計の進んだ端末で始めた、開始時刻が今より後の計測中の記録
  static let futureActiveWorks = StubResponse(
    status: .ok,
    body: """
      [
        {
          "id": "00000000-0000-4000-8000-000000000001", "started_at": "2100-01-01T00:00:00.000Z",
          "label": null
        }
      ]
      """)

  static let noActiveWorks = StubResponse(status: .ok, body: "[]")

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

  static let alreadyFinished = StubResponse(
    status: .conflict,
    body: """
      {"error": {"code": "ACTIVE_WORK_ALREADY_FINISHED", "message": "終了しています", "fields": {}}}
      """)

  static let deleted = StubResponse(status: .noContent, body: "")

  static let notFound = StubResponse(
    status: .notFound,
    body: """
      {"error": {"code": "ACTIVE_WORK_NOT_FOUND", "message": "計測中の記録がありません", "fields": {}}}
      """)
}

nonisolated extension StubTransport {
  /// 計測中の一覧・開始・終了・破棄に、決めた応答を返す
  static func activeWork(
    list: [StubResponse] = [.activeWorks], start: [StubResponse] = [.started],
    finish: [StubResponse] = [.finished], delete: [StubResponse] = [.deleted]
  ) -> StubTransport {
    StubTransport([
      "listActiveWorks": list, "startActiveWork": start, "finishActiveWork": finish,
      "deleteActiveWork": delete,
    ])
  }
}

extension ActiveWorkRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(_ transport: StubTransport = .activeWork()) -> ActiveWorkRepository {
    ActiveWorkRepository(client: Client.stub(transport))
  }
}

extension URL {
  /// テストごとに別の、まだ無いファイル
  static func temporaryFile() -> URL {
    .temporaryDirectory.appending(path: "\(UUID().uuidString).json")
  }
}

extension UnsentWorkRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(
    _ transport: StubTransport = .activeWork(), fileURL: URL = .temporaryFile()
  ) -> UnsentWorkRepository {
    UnsentWorkRepository(activeWorkRepository: .stub(transport), fileURL: fileURL)
  }
}

extension ActiveWorkViewModel {
  /// 通信せずに、決めた応答を返す ViewModel
  static func stub(
    _ transport: StubTransport = .activeWork(), fileURL: URL = .temporaryFile()
  ) -> ActiveWorkViewModel {
    ActiveWorkViewModel(
      repository: .stub(transport),
      unsentWorkRepository: .stub(transport, fileURL: fileURL))
  }
}
