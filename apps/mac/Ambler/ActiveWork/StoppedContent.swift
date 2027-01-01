import SwiftUI

/// 入力画面
struct StoppedContent: View {
  @Binding var startedAt: Date
  @Binding var endedAt: Date
  @Binding var label: Label?
  let isSubmitting: Bool
  let isSubmitFailed: Bool
  let isDiscarding: Bool
  let isDiscardFailed: Bool
  let onSubmit: (String) -> Void
  let onDiscard: () -> Void

  /// 一言
  @State private var title = ""
  /// 捨てる前に確かめるダイアログを出しているか
  @State private var isDiscardAlertPresented = false

  var body: some View {
    Group {
      TextField("何をした？", text: $title)
        .frame(width: 280)
      // 0 時をまたいだ作業も直せるように、時刻だけでなく日付も出す
      DatePicker("開始", selection: $startedAt, in: ...endedAt)
        .fixedSize()
      DatePicker("終了", selection: $endedAt, in: startedAt...)
        .fixedSize()
      LabelSelect(label: $label)
      // 押すと送り、▼ を押すとほかの終わり方を出す
      Menu("送る") {
        Button("捨てる", systemImage: "trash", role: .destructive) {
          isDiscardAlertPresented = true
        }
      } primaryAction: {
        onSubmit(title)
      }
      .fixedSize()
      .discardAlert(
        isPresented: $isDiscardAlertPresented, message: "計測した時間と一言は残りません。",
        onDiscard: onDiscard)
    }
    .disabled(isSubmitting || isDiscarding)
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text(failureMessage ?? " ")
      .foregroundStyle(.secondary)
      .accessibilityHidden(failureMessage == nil)
  }

  /// 送れなかったことや、捨てられなかったことの知らせ。無ければ nil
  private var failureMessage: String? {
    if isDiscardFailed { return "捨てられませんでした。もう一度お試しください" }
    if isSubmitFailed { return "送れませんでした。もう一度「送る」を押してください" }
    return nil
  }
}

#Preview {
  @Previewable @State var startedAt = Date(timeIntervalSinceNow: -3600)
  @Previewable @State var endedAt = Date()
  @Previewable @State var label: Label? = Label.samples[0]
  VStack {
    StoppedContent(
      startedAt: $startedAt, endedAt: $endedAt, label: $label,
      isSubmitting: false, isSubmitFailed: true, isDiscarding: false, isDiscardFailed: false,
      onSubmit: { _ in }, onDiscard: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
