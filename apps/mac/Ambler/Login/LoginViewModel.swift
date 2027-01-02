import AppKit
import Observation

/// ログインの状態
@Observable
final class LoginViewModel {
  enum Status: Equatable {
    case loggedOut
    case loggingIn
    /// ログイン済み。トークンの期限は切れていることがある
    case loggedIn(LoginTokens)
    case failed
  }

  private(set) var status: Status = .loggedOut
  /// ログインし直してもらう必要があるか。トークンが無いときと、API が 401 を返したときに true になる
  private(set) var shouldLogIn = false
  /// ログインしたことがあるか。保存したトークンがあるかで見分ける
  private(set) var hasLoggedIn = false
  private let getTokens: () async throws -> LoginTokens
  private let tokensRepository: LoginTokensRepository
  private var task: Task<Void, Never>?

  init(
    getTokens: @escaping () async throws -> LoginTokens = LoginRepository(
      resource: APIEnvironment.current.url.appending(path: "api").absoluteString,
      openURL: { NSWorkspace.shared.open($0) }
    ).login,
    tokensRepository: LoginTokensRepository = LoginTokensRepository()
  ) {
    self.getTokens = getTokens
    self.tokensRepository = tokensRepository
  }

  /// 保存したトークンがあれば、ログイン済みにする。なければ、ログインを求める
  func loadSavedTokens() {
    guard status == .loggedOut else { return }
    guard let tokens = tokensRepository.getTokens() else {
      requireLogin()
      return
    }
    status = .loggedIn(tokens)
    hasLoggedIn = true
  }

  /// ログインを求める。API が 401 を返したときに呼ぶ
  func requireLogin() {
    shouldLogIn = true
  }

  /// ブラウザでのログインを始める。途中でもう一度呼ぶと、前のログインをやめて始め直す
  func login() async {
    task?.cancel()
    let task = Task {
      status = .loggingIn
      do {
        let tokens = try await getTokens()
        guard !Task.isCancelled else { return }
        try tokensRepository.save(tokens)
        status = .loggedIn(tokens)
        shouldLogIn = false
        hasLoggedIn = true
      } catch {
        guard !Task.isCancelled else { return }
        status = .failed
      }
    }
    self.task = task
    await task.value
  }

  /// 失敗の知らせを閉じる
  func dismissFailure() {
    guard status == .failed else { return }
    status = .loggedOut
  }
}
