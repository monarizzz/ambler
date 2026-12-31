import Foundation
import Security

/// トークンをキーチェーンに保存し、読み出す
struct LoginTokensRepository {
  /// キーチェーンの中で、ほかの項目と区別する名前
  var service = "me.monelog.ambler.login-tokens"
  /// ほかの接続先のトークンを送らないように、接続先ごとに分けて保存する
  var environment = APIEnvironment.current

  private var query: [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: environment.rawValue,
    ]
  }

  func save(_ tokens: LoginTokens) throws {
    let data = try JSONEncoder().encode(tokens)
    // 上書きでは、保存したときのビルドしか読めないままになる。消してから作り直す
    try delete()
    let status = SecItemAdd(query.merging([kSecValueData: data]) { $1 } as CFDictionary, nil)
    guard status == errSecSuccess else { throw LoginTokensRepositoryError.saveFailed(status) }
  }

  /// 保存したトークンを読み出す。無いときと読めないときは nil
  func getTokens() -> LoginTokens? {
    // ビルドし直すと別のアプリと見なされ、読むたびに Mac のパスワードを聞かれる。聞かずに、読めないものとして扱う
    SecKeychainSetUserInteractionAllowed(false)
    defer { SecKeychainSetUserInteractionAllowed(true) }

    var result: CFTypeRef?
    let status = SecItemCopyMatching(
      query.merging([kSecReturnData: true]) { $1 } as CFDictionary, &result)
    guard status == errSecSuccess, let data = result as? Data else { return nil }
    return try? JSONDecoder().decode(LoginTokens.self, from: data)
  }

  func delete() throws {
    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw LoginTokensRepositoryError.deleteFailed(status)
    }
  }
}

enum LoginTokensRepositoryError: Error {
  case saveFailed(OSStatus)
  case deleteFailed(OSStatus)
}
