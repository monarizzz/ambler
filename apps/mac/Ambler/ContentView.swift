import SwiftUI

struct ContentView: View {
  @State private var isMeasuring: Bool = false

  var body: some View {
    VStack {
      if isMeasuring {
        Text("計測中")
      } else {
        Text("こんにちは")
        Button("はじめる") {
          isMeasuring = true
        }
      }
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
}
