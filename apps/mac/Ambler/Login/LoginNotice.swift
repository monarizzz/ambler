import SwiftUI

/// 使っている途中でログインが切れたことの 1 行。今の画面に足して出す
struct LoginNotice: View {
  let viewModel: LoginViewModel

  var body: some View {
    HStack {
      Text("ログインし直してください")
        .foregroundStyle(.secondary)
      LoginButton(title: "ログイン", viewModel: viewModel)
        .buttonStyle(.link)
    }
    // 出たときに下の部品が動かないように、場所はいつも空けておく
    .opacity(viewModel.shouldLogIn ? 1 : 0)
    .disabled(!viewModel.shouldLogIn)
    .accessibilityHidden(!viewModel.shouldLogIn)
  }
}

#Preview {
  let viewModel = LoginViewModel()
  viewModel.requireLogin()
  return LoginNotice(viewModel: viewModel)
    .frame(width: 480, height: 120)
}
