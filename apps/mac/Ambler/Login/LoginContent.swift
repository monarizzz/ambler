import SwiftUI

/// ログイン画面。開いたときにログインが切れていたら、計測前画面の代わりに出す
struct LoginContent: View {
  let viewModel: LoginViewModel

  var body: some View {
    Text("ログインし直してください")
    LoginButton(title: "ログイン", viewModel: viewModel)
      .buttonStyle(.borderedProminent)
  }
}

#Preview {
  VStack {
    LoginContent(viewModel: LoginViewModel())
  }
}
