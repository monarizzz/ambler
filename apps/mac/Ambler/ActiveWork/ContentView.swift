import SwiftUI

struct ContentView: View {
  @Environment(ActiveWorkViewModel.self) private var activeWork

  var body: some View {
    VStack {
      if let startedAt = activeWork.startedAt {
        Text("計測中")
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
          let elapsed = Duration.seconds(context.date.timeIntervalSince(startedAt))
          Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
        }
      } else {
        Text("こんにちは")
        Button("はじめる") {
          activeWork.start()
        }
      }
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
    .environment(ActiveWorkViewModel())
}
