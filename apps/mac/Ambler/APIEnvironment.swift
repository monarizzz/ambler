import APIClient
import Foundation

/// API の接続先
enum APIEnvironment: String {
  case local
  case stg
  case production

  /// このアプリの接続先。開発用のビルドからは、本番に試しの記録を入れないように、本番を選べない
  static let current: APIEnvironment = {
    #if DEBUG
      development(arguments: ProcessInfo.processInfo.arguments)
    #else
      .production
    #endif
  }()

  /// 開発用のビルドの接続先。`--stg` を付けて起動したときだけ stg にする
  static func development(arguments: [String]) -> APIEnvironment {
    arguments.contains("--stg") ? .stg : .local
  }

  var url: URL {
    switch self {
    case .local: URL(string: "http://localhost:8787")!
    case .stg: URL(string: "https://work-stg.monelog.me")!
    case .production: URL(string: "https://work.monelog.me")!
    }
  }

  /// Cloudflare Access へのログインが要るか
  var isLoginRequired: Bool { self != .local }
}

extension Client {
  /// このアプリの接続先を呼ぶクライアント
  static let current = Client(
    apiURL: APIEnvironment.current.url,
    getAccessToken: {
      guard await APIEnvironment.current.isLoginRequired else { return nil }
      return try await AccessTokenRepository.current.getAccessToken()
    })
}
