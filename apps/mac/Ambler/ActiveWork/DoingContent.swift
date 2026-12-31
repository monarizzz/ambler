import SwiftUI

/// 計測中画面
struct DoingContent: View {
  let activeWork: ActiveWork
  let isStartFailed: Bool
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
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text("開始を送れませんでした。計測は続いています")
      .foregroundStyle(.secondary)
      .opacity(isStartFailed ? 1 : 0)
      .accessibilityHidden(!isStartFailed)
  }
}

#Preview("送れた") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isStartFailed: false, onStop: {})
  }
}

#Preview("送れなかった") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isStartFailed: true, onStop: {})
  }
}
