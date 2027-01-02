import SwiftUI

/// ログイン画面。初めて使うときと、開いたときにログインが切れていたときに、計測前画面の代わりに出す
struct LoginContent: View {
  let viewModel: LoginViewModel

  var body: some View {
    VStack(spacing: 20) {
      // 初めて使うときは「し直して」が合わないので、ボタンだけにする
      if viewModel.hasLoggedIn {
        Text("ログインし直してください")
          .font(.system(size: 17))
          .foregroundStyle(Color.appText)
      }
      LoginButton(title: "ログイン", viewModel: viewModel)
        .buttonStyle(.main(.filled))
    }
  }
}

#Preview {
  VStack {
    LoginContent(viewModel: LoginViewModel())
  }
}
