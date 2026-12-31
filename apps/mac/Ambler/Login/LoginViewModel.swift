import AppKit
import Observation

/// ログインの状態
@Observable
final class LoginViewModel {
  enum Status: Equatable {
    case loggedOut
    case loggingIn
    /// ログイン済み。トークンはまだ保存しないため、アプリを終了すると失われる
    case loggedIn(LoginTokens)
    case failed
  }

  private(set) var status: Status = .loggedOut
  private let getTokens: () async throws -> LoginTokens
  private var task: Task<Void, Never>?

  init(
    getTokens: @escaping () async throws -> LoginTokens = LoginRepository(
      openURL: { NSWorkspace.shared.open($0) }
    ).login
  ) {
    self.getTokens = getTokens
  }

  /// ブラウザでのログインを始める。途中でもう一度呼ぶと、前のログインをやめて始め直す
  func login() async {
    task?.cancel()
    let task = Task {
      status = .loggingIn
      do {
        let tokens = try await getTokens()
        guard !Task.isCancelled else { return }
        status = .loggedIn(tokens)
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
