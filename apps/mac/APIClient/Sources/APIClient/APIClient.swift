import Foundation
import HTTPTypes
import OpenAPIRuntime
import OpenAPIURLSession

// API を呼ぶコード（Client など）は、ビルドのたびに openapi.json から生成する

extension Client {
  /// - Parameter getAccessToken: 呼び出しのたびに付けるアクセストークンを返す。nil なら付けず、エラーなら呼び出しをやめる
  public init(
    apiURL: URL,
    transport: any ClientTransport = URLSessionTransport(),
    getAccessToken: @escaping @Sendable () async throws -> String? = { nil }
  ) {
    self.init(
      serverURL: apiURL,
      // API の日時はミリ秒まで付くため、既定の読み取り方を変える
      configuration: Configuration(dateTranscoder: .iso8601WithFractionalSeconds),
      transport: transport,
      middlewares: [AuthMiddleware(getAccessToken: getAccessToken)]
    )
  }
}

/// API の呼び出しに、アクセストークンを付ける
private struct AuthMiddleware: ClientMiddleware {
  let getAccessToken: @Sendable () async throws -> String?

  func intercept(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String,
    next: @Sendable (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
  ) async throws -> (HTTPResponse, HTTPBody?) {
    var request = request
    if let accessToken = try await getAccessToken() {
      request.headerFields[.authorization] = "Bearer \(accessToken)"
    }
    return try await next(request, body, baseURL)
  }
}
