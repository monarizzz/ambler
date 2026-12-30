import SwiftUI

struct ContentView: View {
  var body: some View {
    VStack {
      Text("こんにちは")
      Button("はじめる") {}
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
}
