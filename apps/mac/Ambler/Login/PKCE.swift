import CryptoKit
import Foundation

/// 認可コードを横取りされても、トークンに交換されないようにするための値（RFC 7636）
struct PKCE {
  /// トークンに交換するときに見せる、アプリだけが知る値
  let verifier: String
  /// ログインを始めるときに見せる、verifier のハッシュ
  var challenge: String {
    Data(SHA256.hash(data: Data(verifier.utf8))).base64URLEncodedString()
  }

  /// 推測できない文字列を作る
  static func randomString() -> String {
    // SystemRandomNumberGenerator は、暗号に使える乱数を返す
    Data((0..<32).map { _ in UInt8.random(in: .min ... .max) }).base64URLEncodedString()
  }
}

extension Data {
  /// URL にそのまま載せられる形の Base64
  fileprivate func base64URLEncodedString() -> String {
    base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
  }
}
