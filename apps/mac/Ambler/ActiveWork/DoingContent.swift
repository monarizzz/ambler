import SwiftUI

/// 計測中画面
struct DoingContent: View {
  let activeWork: ActiveWork
  let onStop: () -> Void

  var body: some View {
    Text("計測中")
    if let label = activeWork.label {
      Text(label.name)
    }
    TimelineView(.periodic(from: activeWork.startedAt, by: 1)) { context in
      let elapsed = Duration.seconds(context.date.timeIntervalSince(activeWork.startedAt))
      Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
    }
    Button("おしまい") {
      onStop()
    }
  }
}

#Preview {
  VStack {
    DoingContent(
      activeWork: ActiveWork(startedAt: Date(), label: Label.samples[0]), onStop: {})
  }
}
