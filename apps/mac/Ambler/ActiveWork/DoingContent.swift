import SwiftUI

/// 計測中画面
struct DoingContent: View {
  let activeWork: ActiveWork
  let isDiscarding: Bool
  let isDiscardFailed: Bool
  let onStop: () -> Void
  let onDiscard: () -> Void

  /// 捨てる前に確かめるダイアログを出しているか
  @State private var isDiscardAlertPresented = false

  var body: some View {
    TimelineView(.periodic(from: activeWork.startedAt, by: 1)) { context in
      let elapsed = Duration.seconds(context.date.timeIntervalSince(activeWork.startedAt))
      Text(elapsed.formatted(.time(pattern: .hourMinuteSecond)))
        .font(.system(size: 120, weight: .light))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .foregroundStyle(Color.appText)
    }
    if let label = activeWork.label {
      LabelName(label: label)
        .padding(.horizontal, 18)
        .frame(height: 43)
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.appBorder) }
    }
    Group {
      Button("おしまい", systemImage: "square") {
        onStop()
      }
      .buttonStyle(.main(.outlined))
      Button("捨てる", systemImage: "trash") {
        isDiscardAlertPresented = true
      }
      .buttonStyle(.plain)
      .font(.system(size: 16, weight: .medium))
      .foregroundStyle(Color.appTextMuted)
      .discardAlert(
        isPresented: $isDiscardAlertPresented, message: "計測した時間は残りません。",
        onDiscard: onDiscard)
    }
    .disabled(isDiscarding)
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text("捨てられませんでした。計測は続いています")
      .font(.system(size: 14))
      .foregroundStyle(Color.appTextMuted)
      .opacity(isDiscardFailed ? 1 : 0)
      .accessibilityHidden(!isDiscardFailed)
  }
}

#Preview("計測中") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isDiscarding: false, isDiscardFailed: false,
      onStop: {}, onDiscard: {})
  }
}

#Preview("捨てられなかった") {
  VStack {
    DoingContent(
      activeWork: ActiveWork(id: UUID(), startedAt: Date(), label: Label.samples[0]),
      isDiscarding: false, isDiscardFailed: true,
      onStop: {}, onDiscard: {})
  }
}
