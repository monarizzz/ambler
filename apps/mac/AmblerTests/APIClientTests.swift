import APIClient
import Foundation
import Testing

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

@Test("API が 401 を返したときだけ、未ログインと知らせる")
func notifiesUnauthorized() async throws {
  let transport = StubTransport([
    "listLabels": [StubResponse(status: .ok, body: "[]"), .unauthorized]
  ])

  try await confirmation(expectedCount: 1) { notified in
    let client = Client(
      apiURL: URL(string: "http://localhost")!, transport: transport,
      onUnauthorized: { notified() })

    _ = try await client.listLabels()
    _ = try await client.listLabels()
  }
}
