import Foundation

/// API の呼び出しに付けるアクセストークンを返す。期限が近ければ、先に更新する
final class AccessTokenRepository {
  /// 更新を 1 回にまとめるため、アプリの中で 1 つだけ使う
  static let current = AccessTokenRepository()

  /// 送っている間に切れないように、期限のこの秒数前から更新する
  private static let refreshMargin: TimeInterval = 60

  private let tokensRepository: LoginTokensRepository
  private let refresh: (LoginTokens) async throws -> LoginTokens
  /// 途中の更新。リフレッシュトークンは更新のたびに変わるため、重なった呼び出しは同じ更新を待つ
  private var refreshTask: Task<String, any Error>?

  init(
    tokensRepository: LoginTokensRepository = LoginTokensRepository(),
    refresh: @escaping (LoginTokens) async throws -> LoginTokens = LoginRepository.current.refresh
  ) {
    self.tokensRepository = tokensRepository
    self.refresh = refresh
  }

  /// ログインしていなければ nil。更新できなければエラーにし、保存したトークンは残す
  func getAccessToken() async throws -> String? {
    guard let tokens = tokensRepository.getTokens() else { return nil }
    guard tokens.expiresAt.timeIntervalSinceNow < Self.refreshMargin else {
      return tokens.accessToken
    }
    if let refreshTask { return try await refreshTask.value }

    let task = Task {
      defer { refreshTask = nil }
      let newTokens = try await refresh(tokens)
      // 更新の間にログインし直していたら、そのトークンを上書きしない
      if let saved = tokensRepository.getTokens(), saved != tokens { return saved.accessToken }
      try tokensRepository.save(newTokens)
      return newTokens.accessToken
    }
    refreshTask = task
    return try await task.value
  }
}
