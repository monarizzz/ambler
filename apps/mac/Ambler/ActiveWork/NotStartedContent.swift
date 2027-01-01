import SwiftUI

/// 計測前画面
struct NotStartedContent: View {
  let onStart: (Label?) -> Void

  @State private var label: Label?

  var body: some View {
    Text("こんにちは")
    LabelSelect(label: $label)
    Button("はじめる") {
      onStart(label)
    }
  }
}

#Preview {
  VStack {
    NotStartedContent(onStart: { _ in })
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
