import SwiftUI

@main
struct AmblerApp: App {
  @State private var activeWorkViewModel = ActiveWorkViewModel()

  var body: some Scene {
    // 計測中の状態は 1 つなので、ウィンドウも 1 つにする
    Window("Ambler", id: "main") {
      ContentView()
        .environment(activeWorkViewModel)
    }
  }
}
