import AppKit

/// Cloudflare Access からトークンを受け取る。ブラウザでログインするか、前に受け取ったトークンを更新する。流れは docs/mac/requirements.md の「認証」
struct LoginRepository {
  /// このアプリの接続先にログインする Repository
  static let current = LoginRepository(
    resource: APIEnvironment.current.url.appending(path: "api").absoluteString,
    openURL: { NSWorkspace.shared.open($0) })

  private static let endpoint = URL(
    string: "https://monelog.cloudflareaccess.com/cdn-cgi/access/oauth")!

  /// トークンで使えるようにする API
  let resource: String
  /// ブラウザで開く
  let openURL: (URL) -> Void
  var send: (URLRequest) async throws -> (Data, URLResponse) = {
    try await URLSession.shared.data(for: $0)
  }
  /// ブラウザを閉じられたときに、待ち受けたままにしない
  var timeout: Duration = .seconds(300)

  func login() async throws -> LoginTokens {
    let server = try LoginCallbackServer()
    defer { server.stop() }
    let redirectURL = try await server.start()

    let clientId = try await registerClient(redirectURL: redirectURL)
    let pkce = PKCE(verifier: PKCE.randomString())
    let state = PKCE.randomString()
    openURL(
      authorizationURL(
        clientId: clientId, redirectURL: redirectURL, challenge: pkce.challenge, state: state))

    let timer = Task {
      try await Task.sleep(for: timeout)
      server.stop()
    }
    defer { timer.cancel() }

    for await url in server.callbacks {
      // state が違うものは、このログインの結果ではないので無視する
      guard let code = try Self.code(callbackURL: url, state: state) else { continue }
      return try await exchange(
        code: code, clientId: clientId, redirectURL: redirectURL, verifier: pkce.verifier)
    }
    try Task.checkCancellation()
    throw LoginError.timedOut
  }

  /// アプリを Access に登録する。戻り先のポートが毎回変わるため、ログインのたびに登録する
  private func registerClient(redirectURL: URL) async throws -> String {
    struct Body: Encodable {
      let clientName = "Ambler"
      let redirectUris: [String]
      // アプリに秘密の値を持たせない
      let tokenEndpointAuthMethod = "none"
      let grantTypes = ["authorization_code", "refresh_token"]
      let responseTypes = ["code"]
      let resource: String
    }
    struct Response: Decodable {
      let clientId: String
    }

    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    var request = URLRequest(url: Self.endpoint.appending(path: "registration"))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try encoder.encode(
      Body(redirectUris: [redirectURL.absoluteString], resource: resource))
    return try await response(Response.self, for: request).clientId
  }

  private func authorizationURL(
    clientId: String, redirectURL: URL, challenge: String, state: String
  ) -> URL {
    Self.endpoint.appending(path: "authorization").appending(queryItems: [
      URLQueryItem(name: "response_type", value: "code"),
      URLQueryItem(name: "client_id", value: clientId),
      URLQueryItem(name: "redirect_uri", value: redirectURL.absoluteString),
      URLQueryItem(name: "code_challenge", value: challenge),
      URLQueryItem(name: "code_challenge_method", value: "S256"),
      URLQueryItem(name: "state", value: state),
      URLQueryItem(name: "resource", value: resource),
    ])
  }

  /// 戻ってきた URL から認可コードを取り出す。このログインの結果でなければ nil
  static func code(callbackURL: URL, state: String) throws -> String? {
    let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems ?? []
    func value(_ name: String) -> String? { items.first { $0.name == name }?.value }

    guard value("state") == state else { return nil }
    guard let code = value("code") else { throw LoginError.denied }
    return code
  }

  /// 認可コードをトークンに交換する
  private func exchange(
    code: String, clientId: String, redirectURL: URL, verifier: String
  ) async throws -> LoginTokens {
    try await requestTokens(
      clientId: clientId,
      queryItems: [
        URLQueryItem(name: "grant_type", value: "authorization_code"),
        URLQueryItem(name: "code", value: code),
        URLQueryItem(name: "redirect_uri", value: redirectURL.absoluteString),
        URLQueryItem(name: "code_verifier", value: verifier),
      ])
  }

  /// リフレッシュトークンを送り、新しいトークンを受け取る。リフレッシュトークンも新しくなる
  func refresh(_ tokens: LoginTokens) async throws -> LoginTokens {
    try await requestTokens(
      clientId: tokens.clientId,
      queryItems: [
        URLQueryItem(name: "grant_type", value: "refresh_token"),
        URLQueryItem(name: "refresh_token", value: tokens.refreshToken),
      ])
  }

  private func requestTokens(
    clientId: String, queryItems: [URLQueryItem]
  ) async throws -> LoginTokens {
    struct Response: Decodable {
      let accessToken: String
      let refreshToken: String
      let expiresIn: TimeInterval
    }

    var form = URLComponents()
    form.queryItems =
      queryItems + [
        URLQueryItem(name: "client_id", value: clientId),
        URLQueryItem(name: "resource", value: resource),
      ]
    var request = URLRequest(url: Self.endpoint.appending(path: "token"))
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    // フォームでは「+」が空白として読まれるため、置き換える
    request.httpBody = Data(
      (form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").utf8)

    let requestedAt = Date()
    let response = try await response(Response.self, for: request)
    return LoginTokens(
      clientId: clientId,
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
      expiresAt: requestedAt.addingTimeInterval(response.expiresIn)
    )
  }

  private func response<Response: Decodable>(
    _ type: Response.Type, for request: URLRequest
  ) async throws -> Response {
    let (data, response) = try await send(request)
    guard let status = (response as? HTTPURLResponse)?.statusCode, 200..<300 ~= status else {
      throw LoginError.unexpectedResponse
    }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(type, from: data)
  }
}

enum LoginError: Error {
  /// 待ち受けを始められなかった
  case cannotListen
  /// ブラウザでログインをやめた、または許可されなかった
  case denied
  /// ログインの結果が届かなかった
  case timedOut
  /// Access がエラーを返した
  case unexpectedResponse
}
