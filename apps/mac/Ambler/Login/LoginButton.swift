import SwiftUI

/// ブラウザでのログインを始めるボタン
struct LoginButton: View {
  let title: String
  let viewModel: LoginViewModel

  var body: some View {
    Button(title) {
      Task {
        await viewModel.login()
        // ブラウザに移っているので、結果が見えるようにアプリへ戻す
        NSApp.activate()
      }
    }
  }
}
