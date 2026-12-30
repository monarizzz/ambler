import SwiftUI

struct ContentView: View {
  @State private var startedAt: Date? = nil

  var body: some View {
    VStack {
      if let startedAt {
        Text("計測中")
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
          let elapsed = Duration.seconds(context.date.timeIntervalSince(startedAt))
          Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
        }
      } else {
        Text("こんにちは")
        Button("はじめる") {
          startedAt = Date()
        }
      }
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
}
