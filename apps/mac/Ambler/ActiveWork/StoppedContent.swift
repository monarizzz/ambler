import SwiftUI

/// 入力画面
struct StoppedContent: View {
  @Binding var startedAt: Date
  @Binding var endedAt: Date
  @Binding var label: Label?
  let isSubmitting: Bool
  let isSubmitFailed: Bool
  let onSubmit: (String) -> Void

  /// 一言
  @State private var title = ""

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
      Button("送る") {
        onSubmit(title)
      }
    }
    .disabled(isSubmitting)
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text("送れませんでした。もう一度「送る」を押してください")
      .foregroundStyle(.secondary)
      .opacity(isSubmitFailed ? 1 : 0)
      .accessibilityHidden(!isSubmitFailed)
  }
}

#Preview {
  @Previewable @State var startedAt = Date(timeIntervalSinceNow: -3600)
  @Previewable @State var endedAt = Date()
  @Previewable @State var label: Label? = Label.samples[0]
  VStack {
    StoppedContent(
      startedAt: $startedAt, endedAt: $endedAt, label: $label,
      isSubmitting: false, isSubmitFailed: true, onSubmit: { _ in })
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
