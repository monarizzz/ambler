import SwiftUI

struct LabelSelect: View {
  let labels: [Label]
  /// 選択中のラベル
  @Binding var label: Label?

  var body: some View {
    Picker("ラベル", selection: $label) {
      Text("なし").tag(nil as Label?)
      ForEach(labels) { label in
        Text(label.name).tag(label as Label?)
      }
    }
  }
}

#Preview {
  @Previewable @State var label: Label?
  LabelSelect(labels: Label.samples, label: $label)
}
