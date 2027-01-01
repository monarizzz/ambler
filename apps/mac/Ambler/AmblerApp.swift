import APIClient
import Network
import SwiftUI

@main
struct AmblerApp: App {
  @State private var activeWorkViewModel: ActiveWorkViewModel
  @State private var labelViewModel: LabelViewModel
  @State private var loginViewModel: LoginViewModel

  init() {
    let loginViewModel = LoginViewModel()
    if APIEnvironment.current.isLoginRequired { loginViewModel.loadSavedTokens() }
    _loginViewModel = State(initialValue: loginViewModel)

    let client = Client.current(onUnauthorized: { await loginViewModel.requireLogin() })
    _activeWorkViewModel = State(
      initialValue: ActiveWorkViewModel(repository: ActiveWorkRepository(client: client)))
    _labelViewModel = State(
      initialValue: LabelViewModel(repository: LabelRepository(client: client)))
  }

  var body: some Scene {
    // 計測中の状態は 1 つなので、ウィンドウも 1 つにする
    Window("Ambler", id: "main") {
      ContentView()
        .environment(activeWorkViewModel)
        .environment(labelViewModel)
        .environment(loginViewModel)
        .task { await labelViewModel.load() }
        .task { await activeWorkViewModel.resume() }
        .task { await activeWorkViewModel.resend() }
        .task {
          // 最初に届くのは今の状態で、開いたときの送り直しと重なるので除く
          for await path in NWPathMonitor().dropFirst() where path.status == .satisfied {
            await activeWorkViewModel.resend()
          }
        }
        .onChange(of: loginViewModel.status) { _, status in
          // ログインする前は読み込めていないので、読み込み直す
          guard case .loggedIn = status else { return }
          Task { await labelViewModel.load() }
          Task { await activeWorkViewModel.resume() }
          Task { await activeWorkViewModel.resend() }
        }
        .alert(
          "ログインできませんでした",
          isPresented: Binding(
            get: { loginViewModel.status == .failed },
            set: { if !$0 { loginViewModel.dismissFailure() } }
          )
        ) {}
    }
    .commands {
      LoginCommands(viewModel: loginViewModel, environment: .current)
    }
  }
}
