import APIClient
import Foundation
import HTTPTypes
import OpenAPIRuntime

@testable import Ambler

/// 通信の代わりに、決めた応答を返す
struct StubTransport: ClientTransport {
  let status: HTTPResponse.Status
  let body: String

  func send(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String
  ) async throws -> (HTTPResponse, HTTPBody?) {
    let response = HTTPResponse(status: status, headerFields: [.contentType: "application/json"])
    return (response, HTTPBody(self.body))
  }
}

extension LabelRepository {
  /// 通信せずに、決めた応答を返す Repository
  static func stub(status: HTTPResponse.Status, body: String) -> LabelRepository {
    let client = Client(
      serverURL: URL(string: "http://localhost")!,
      transport: StubTransport(status: status, body: body)
    )
    return LabelRepository(client: client)
  }
}
