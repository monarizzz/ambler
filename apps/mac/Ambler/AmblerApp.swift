import SwiftUI

@main
struct AmblerApp: App {
  @State private var activeWorkViewModel = ActiveWorkViewModel()
  @State private var labelViewModel = LabelViewModel()
  @State private var loginViewModel = LoginViewModel()

  var body: some Scene {
    // 計測中の状態は 1 つなので、ウィンドウも 1 つにする
    Window("Ambler", id: "main") {
      ContentView()
        .environment(activeWorkViewModel)
        .environment(labelViewModel)
        .task { await labelViewModel.load() }
        .task { loginViewModel.loadSavedTokens() }
        .alert(
          "ログインできませんでした",
          isPresented: Binding(
            get: { loginViewModel.status == .failed },
            set: { if !$0 { loginViewModel.dismissFailure() } }
          )
        ) {}
    }
    .commands { LoginCommands(viewModel: loginViewModel) }
  }
}
