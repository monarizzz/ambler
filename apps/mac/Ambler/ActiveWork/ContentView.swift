import SwiftUI

struct ContentView: View {
  @Environment(ActiveWorkViewModel.self) private var viewModel
  /// 計測前画面で選んでいるラベル
  @State private var label: Label?

  var body: some View {
    VStack {
      if let activeWork = viewModel.activeWork {
        Text("計測中")
        if let label = activeWork.label {
          Text(label.name)
        }
        TimelineView(.periodic(from: activeWork.startedAt, by: 1)) { context in
          let elapsed = Duration.seconds(context.date.timeIntervalSince(activeWork.startedAt))
          Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
        }
      } else {
        Text("こんにちは")
        LabelSelect(labels: Label.samples, label: $label)
          .fixedSize()
        Button("はじめる") {
          viewModel.start(label: label)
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
