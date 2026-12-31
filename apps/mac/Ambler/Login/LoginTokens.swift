import Foundation

/// ログインで受け取るトークン
struct LoginTokens: Codable, Equatable {
  /// ログインのたびに Access に登録するアプリの ID。トークンの更新にも同じものが要る
  let clientId: String
  let accessToken: String
  let refreshToken: String
  /// アクセストークンの期限
  let expiresAt: Date
}
