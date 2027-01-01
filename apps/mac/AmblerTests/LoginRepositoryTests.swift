import Foundation
import Network
import Testing

@testable import Ambler

struct LoginRepositoryTests {
  @Test("ブラウザでログインすると、認可コードを交換してトークンを受け取る")
  func getsTokens() async throws {
    let access = StubAccess()
    var opened: [String: String] = [:]
    let repository = LoginRepository(
      resource: "https://work-stg.monelog.me/api",
      openURL: { url in
        opened = queryItems(url.query(percentEncoded: true) ?? "")
        Task { try await returnFromBrowser(url, ["code": "code-1"]) }
      },
      send: access.send)

    let tokens = try await repository.login()

    #expect(tokens.clientId == "client-1")
    #expect(tokens.accessToken == "access-1")
    #expect(tokens.refreshToken == "refresh-1")
    #expect(abs(tokens.expiresAt.timeIntervalSinceNow - 900) < 10)
    let form = try #require(access.tokenForm)
    #expect(form["grant_type"] == "authorization_code")
    #expect(form["code"] == "code-1")
    #expect(form["client_id"] == "client-1")
    #expect(form["resource"] == "https://work-stg.monelog.me/api")
    #expect(PKCE(verifier: form["code_verifier"] ?? "").challenge == opened["code_challenge"])
  }

  @Test("リフレッシュトークンを送ると、ブラウザを開かずに新しいトークンを受け取る")
  func refreshesTokens() async throws {
    let access = StubAccess()
    var isOpened = false
    let repository = LoginRepository(
      resource: "https://work-stg.monelog.me/api", openURL: { _ in isOpened = true },
      send: access.send)

    let tokens = try await repository.refresh(
      LoginTokens(
        clientId: "client-0", accessToken: "access-0", refreshToken: "refresh-0",
        expiresAt: Date()))

    #expect(tokens.clientId == "client-0")
    #expect(tokens.accessToken == "access-1")
    #expect(tokens.refreshToken == "refresh-1")
    #expect(abs(tokens.expiresAt.timeIntervalSinceNow - 900) < 10)
    #expect(!isOpened)
    #expect(
      access.tokenForm == [
        "grant_type": "refresh_token", "refresh_token": "refresh-0", "client_id": "client-0",
        "resource": "https://work-stg.monelog.me/api",
      ])
  }

  @Test("ブラウザでログインをやめると、エラーになる")
  func throwsWhenDenied() async {
    let repository = LoginRepository(
      resource: "https://work-stg.monelog.me/api",
      openURL: { url in Task { try await returnFromBrowser(url, ["error": "access_denied"]) } },
      send: StubAccess().send)

    await #expect(throws: LoginError.denied) { try await repository.login() }
  }

  @Test("ほかから届いた結果は無視し、待っても結果が届かなければ、エラーになる")
  func ignoresOtherState() async {
    let access = StubAccess()
    let repository = LoginRepository(
      resource: "https://work-stg.monelog.me/api",
      openURL: { url in
        Task { try await returnFromBrowser(url, ["code": "code-1", "state": "other"]) }
      },
      send: access.send, timeout: .milliseconds(500))

    await #expect(throws: LoginError.timedOut) { try await repository.login() }
    #expect(access.tokenForm == nil)
  }

  @Test("Access がエラーを返すと、ブラウザを開かずにエラーになる")
  func throwsOnErrorResponse() async {
    var isOpened = false
    let repository = LoginRepository(
      resource: "https://work-stg.monelog.me/api",
      openURL: { _ in isOpened = true },
      send: { (Data(), httpResponse($0, status: 400)) })

    await #expect(throws: LoginError.unexpectedResponse) { try await repository.login() }
    #expect(!isOpened)
  }

  @Test("戻り先へのリクエストが分かれて届いても、受け取る", .timeLimit(.minutes(1)))
  func receivesSplitRequest() async throws {
    let server = try LoginCallbackServer()
    defer { server.stop() }
    let port = try #require(try await server.start().port)
    let connection = NWConnection(
      host: "127.0.0.1", port: .init(rawValue: UInt16(port))!, using: .tcp)
    connection.start(queue: .main)
    defer { connection.cancel() }

    connection.send(content: Data("GET /callback?co".utf8), completion: .idempotent)
    try await Task.sleep(for: .milliseconds(200))
    connection.send(
      content: Data("de=code-1&state=state-1 HTTP/1.1\r\n".utf8), completion: .idempotent)

    for await url in server.callbacks {
      #expect(url.query() == "code=code-1&state=state-1")
      return
    }
  }

  @Test("PKCE のハッシュが、RFC 7636 の例と同じになる")
  func makesChallenge() {
    let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")

    #expect(pkce.challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
  }

  @Test(
    "戻り先でないリクエストは受け取らない",
    arguments: ["GET /favicon.ico HTTP/1.1\r\n", "POST /callback?code=1 HTTP/1.1\r\n", ""])
  func ignoresOtherRequests(request: String) {
    #expect(LoginCallbackServer.callbackURL(request: request) == nil)
  }
}

/// ブラウザの代わりに、ログインを終えて戻り先を開く。state は、指定しなければ受け取ったものを返す
private func returnFromBrowser(_ url: URL, _ result: [String: String]) async throws {
  let query = queryItems(url.query(percentEncoded: true) ?? "")
  let items = ["state": query["state"] ?? ""].merging(result) { $1 }
  let redirectURL = URL(string: query["redirect_uri"]!)!
  _ = try await URLSession.shared.data(
    from: redirectURL.appending(queryItems: items.map { URLQueryItem(name: $0, value: $1) }))
}

private func queryItems(_ query: String) -> [String: String] {
  var components = URLComponents()
  components.percentEncodedQuery = query
  return Dictionary(
    uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
}

private func httpResponse(_ request: URLRequest, status: Int) -> HTTPURLResponse {
  HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
}

/// Access の代わりに、登録とトークンの交換に答える
private final class StubAccess {
  /// トークンの交換で送られた内容
  private(set) var tokenForm: [String: String]?

  func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
    if request.url!.lastPathComponent == "registration" {
      return (Data(#"{"client_id": "client-1"}"#.utf8), httpResponse(request, status: 201))
    }
    tokenForm = queryItems(String(decoding: request.httpBody ?? Data(), as: UTF8.self))
    let body =
      #"{"access_token": "access-1", "refresh_token": "refresh-1", "expires_in": 900}"#
    return (Data(body.utf8), httpResponse(request, status: 200))
  }
}
