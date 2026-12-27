import SwiftUI

@main
struct MonelogWorkApp: App {
  var body: some Scene {
    /* 計測中の状態は 1 つなので、ウィンドウも 1 つにする */
    Window("Monelog Work", id: "main") {
      ContentView()
    }
  }
}
