import SwiftUI

/// アプリのメニューに出すログインの操作
struct LoginCommands: Commands {
  let viewModel: LoginViewModel

  var body: some Commands {
    CommandGroup(after: .appInfo) {
      Button(title) {
        Task {
          await viewModel.login()
          // ブラウザに移っているので、結果が見えるようにアプリへ戻す
          NSApp.activate()
        }
      }
    }
  }

  private var title: String {
    switch viewModel.status {
    case .loggedOut, .failed: "stg にログイン…"
    case .loggingIn: "stg へのログインを始め直す…"
    case .loggedIn: "stg にログイン済み（ログインし直す…）"
    }
  }
}
