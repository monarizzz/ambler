import SwiftUI

/// 入力画面
struct StoppedContent: View {
  @Binding var startedAt: Date
  @Binding var endedAt: Date
  @Binding var label: Label?
  let onSubmit: () -> Void

  /// 一言。API につなぐまでは、送っても残らない
  @State private var title = ""

  var body: some View {
    TextField("何をした？", text: $title)
      .frame(width: 280)
    // 0 時をまたいだ作業も直せるように、時刻だけでなく日付も出す
    DatePicker("開始", selection: $startedAt, in: ...endedAt)
      .fixedSize()
    DatePicker("終了", selection: $endedAt, in: startedAt...)
      .fixedSize()
    LabelSelect(label: $label)
    Button("送る") {
      onSubmit()
    }
  }
}

#Preview {
  @Previewable @State var startedAt = Date(timeIntervalSinceNow: -3600)
  @Previewable @State var endedAt = Date()
  @Previewable @State var label: Label? = Label.samples[0]
  VStack {
    StoppedContent(startedAt: $startedAt, endedAt: $endedAt, label: $label, onSubmit: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
