/// ログインで受け取るトークン。更新はせず、切れたらログインし直すので、アクセストークンだけを持つ
struct LoginTokens: Codable, Equatable {
  let accessToken: String
}
