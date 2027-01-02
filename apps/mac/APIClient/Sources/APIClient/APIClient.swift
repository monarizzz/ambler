import Foundation
import HTTPTypes
import OpenAPIRuntime
import OpenAPIURLSession

// API を呼ぶコード（Client など）は、ビルドのたびに openapi.json から生成する

extension Client {
  /// - Parameter getAccessToken: 呼び出しのたびに付けるアクセストークンを返す。nil なら付けない
  /// - Parameter onUnauthorized: API が 401（未ログイン）を返すたびに呼ぶ
  public init(
    apiURL: URL,
    transport: any ClientTransport = URLSessionTransport(),
    getAccessToken: @escaping @Sendable () async -> String? = { nil },
    onUnauthorized: @escaping @Sendable () async -> Void = {}
  ) {
    self.init(
      serverURL: apiURL,
      // API の日時はミリ秒まで付くため、既定の読み取り方を変える
      configuration: Configuration(dateTranscoder: .iso8601WithFractionalSeconds),
      transport: transport,
      middlewares: [
        AuthMiddleware(getAccessToken: getAccessToken, onUnauthorized: onUnauthorized)
      ]
    )
  }
}

/// API の呼び出しにアクセストークンを付け、未ログインと返ってきたら知らせる
private struct AuthMiddleware: ClientMiddleware {
  let getAccessToken: @Sendable () async -> String?
  let onUnauthorized: @Sendable () async -> Void

  func intercept(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String,
    next: @Sendable (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
  ) async throws -> (HTTPResponse, HTTPBody?) {
    var request = request
    if let accessToken = await getAccessToken() {
      request.headerFields[.authorization] = "Bearer \(accessToken)"
    }
    let (response, responseBody) = try await next(request, body, baseURL)
    if response.status == .unauthorized { await onUnauthorized() }
    return (response, responseBody)
  }
}
