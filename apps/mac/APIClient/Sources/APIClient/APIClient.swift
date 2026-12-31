import Foundation
import OpenAPIRuntime
import OpenAPIURLSession

// API を呼ぶコード（Client など）は、ビルドのたびに openapi.json から生成する

extension Client {
  /// 手元の API（`pnpm dev:server`）を呼ぶクライアント
  public static let local = Client(
    apiURL: URL(string: "http://localhost:8787")!, transport: URLSessionTransport())

  /// API の日時はミリ秒まで付くため、既定の読み取り方を変える
  public init(apiURL: URL, transport: any ClientTransport) {
    self.init(
      serverURL: apiURL,
      configuration: Configuration(dateTranscoder: .iso8601WithFractionalSeconds),
      transport: transport
    )
  }
}
