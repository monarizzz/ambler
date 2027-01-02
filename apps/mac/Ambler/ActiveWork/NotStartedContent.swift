import SwiftUI

/// 計測前画面
struct NotStartedContent: View {
  let isResumeFailed: Bool
  let onStart: (Label?) -> Void
  let onResume: () -> Void

  @State private var label: Label?

  var body: some View {
    LabelSelect(label: $label)
    Button("はじめる", systemImage: "play") {
      onStart(label)
    }
    .buttonStyle(.main(.filled))
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    HStack {
      Text("計測中の記録があるか確認できませんでした")
        .foregroundStyle(Color.appTextMuted)
      Button("読み込み直す") {
        onResume()
      }
      .buttonStyle(.link)
    }
    .font(.system(size: 14))
    .opacity(isResumeFailed ? 1 : 0)
    .disabled(!isResumeFailed)
    .accessibilityHidden(!isResumeFailed)
  }
}

#Preview("確認できた") {
  VStack {
    NotStartedContent(isResumeFailed: false, onStart: { _ in }, onResume: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}

#Preview("確認できなかった") {
  VStack {
    NotStartedContent(isResumeFailed: true, onStart: { _ in }, onResume: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
