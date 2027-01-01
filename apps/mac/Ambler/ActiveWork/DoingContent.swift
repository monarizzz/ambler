import SwiftUI

/// 計測中画面
struct DoingContent: View {
  let activeWork: ActiveWork
  let isStartFailed: Bool
  let isDiscarding: Bool
  let isDiscardFailed: Bool
  let onStop: () -> Void
  let onDiscard: () -> Void

  /// 捨てる前に確かめるダイアログを出しているか
  @State private var isDiscardAlertPresented = false

  var body: some View {
    Text("計測中")
    if let label = activeWork.label {
      Text(label.name)
    }
    TimelineView(.periodic(from: activeWork.startedAt, by: 1)) { context in
      let elapsed = Duration.seconds(context.date.timeIntervalSince(activeWork.startedAt))
      Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
    }
    Group {
      Button("おしまい") {
        onStop()
      }
      Button("捨てる", systemImage: "trash") {
        isDiscardAlertPresented = true
      }
      .buttonStyle(.borderless)
      .discardAlert(
        isPresented: $isDiscardAlertPresented, message: "計測した時間は残りません。",
        onDiscard: onDiscard)
    }
    .disabled(isDiscarding)
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text(failureMessage ?? " ")
      .foregroundStyle(.secondary)
      .accessibilityHidden(failureMessage == nil)
  }

  /// 送れなかったことや、捨てられなかったことの知らせ。無ければ nil
  private var failureMessage: String? {
    if isDiscardFailed { return "捨てられませんでした。計測は続いています" }
    if isStartFailed { return "開始を送れませんでした。計測は続いています" }
    return nil
  }
}

#Preview("送れた") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isStartFailed: false, isDiscarding: false, isDiscardFailed: false,
      onStop: {}, onDiscard: {})
  }
}

#Preview("送れなかった") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isStartFailed: true, isDiscarding: false, isDiscardFailed: false,
      onStop: {}, onDiscard: {})
  }
}

#Preview("捨てられなかった") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isStartFailed: false, isDiscarding: false, isDiscardFailed: true,
      onStop: {}, onDiscard: {})
  }
}
