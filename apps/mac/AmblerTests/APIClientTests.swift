import APIClient
import Foundation
import Testing

@testable import Ambler

@Test("openapi.json から生成した型で、API のラベルを読み取れる")
func decodesLabel() throws {
  let json = Data(##"{"id":"1","name":"開発","color":"#ff0000"}"##.utf8)

  let label = try JSONDecoder().decode(Components.Schemas.Label.self, from: json)

  #expect(label.name == "開発")
}

@Test("アクセストークンがあれば、API の呼び出しに付ける", arguments: ["access-1", nil])
func sendsAccessToken(accessToken: String?) async throws {
  let transport = StubTransport(["listLabels": [.unauthorized]])
  let client = Client(
    apiURL: URL(string: "http://localhost")!, transport: transport,
    getAccessToken: { accessToken })

  _ = try await client.listLabels()

  #expect(await transport.sent.map(\.authorization) == [accessToken.map { "Bearer \($0)" }])
}

@Test("アクセストークンを用意できなければ、API を呼ばずにエラーになる")
func throwsWithoutSendingWhenAccessTokenFails() async {
  let transport = StubTransport(["listLabels": [.unauthorized]])
  let client = Client(
    apiURL: URL(string: "http://localhost")!, transport: transport,
    getAccessToken: { throw LoginError.unexpectedResponse })

  await #expect(throws: (any Error).self) { try await client.listLabels() }
  #expect(await transport.sent.isEmpty)
}
