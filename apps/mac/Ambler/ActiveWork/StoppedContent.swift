import SwiftUI

/// 入力画面
struct StoppedContent: View {
  let onSubmit: () -> Void

  /// 一言。API につなぐまでは、送っても残らない
  @State private var title = ""

  var body: some View {
    TextField("何をした？", text: $title)
      .frame(width: 280)
    Button("送る") {
      onSubmit()
    }
  }
}

#Preview {
  VStack {
    StoppedContent(onSubmit: {})
  }
}
