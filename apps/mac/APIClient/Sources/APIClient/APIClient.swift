import Foundation
import OpenAPIURLSession

// API を呼ぶコード（Client など）は、ビルドのたびに openapi.json から生成する

extension Client {
  /// 手元の API（`pnpm dev:server`）を呼ぶクライアント
  public static let local = Client(
    serverURL: URL(string: "http://localhost:8787")!,
    transport: URLSessionTransport()
  )
}
