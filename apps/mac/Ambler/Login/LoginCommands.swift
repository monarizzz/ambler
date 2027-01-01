import SwiftUI

/// アプリのメニューに出すログインの操作
struct LoginCommands: Commands {
  let viewModel: LoginViewModel
  let environment: APIEnvironment

  var body: some Commands {
    CommandGroup(after: .appInfo) {
      if environment.isLoginRequired {
        LoginButton(title: title, viewModel: viewModel)
      }
    }
  }

  private var title: String {
    let destination = environment == .stg ? "stg に" : ""
    return switch viewModel.status {
    case .loggedOut, .failed: "\(destination)ログイン…"
    case .loggingIn: "\(destination)ログインし直す…"
    case .loggedIn: "\(destination)ログイン済み（ログインし直す…）"
    }
  }
}
