import SwiftUI

/// ラベル選び。読み込み中や失敗のときも、「なし」のまま先に進める
struct LabelSelect: View {
  @Environment(LabelViewModel.self) private var viewModel
  /// 選択中のラベル
  @Binding var label: Label?
  /// 枠で囲んだ中に置くとき。線の代わりに、薄い色で塗る
  var isInCard = false

  var body: some View {
    Menu {
      Picker("ラベル", selection: $label) {
        Text("なし").tag(nil as Label?)
        ForEach(viewModel.labels) { label in
          Text(label.name).tag(label as Label?)
        }
      }
      .pickerStyle(.inline)
      .labelsHidden()
    } label: {
      HStack(spacing: 10) {
        LabelName(label: label)
        Image(systemName: "chevron.down")
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(Color.appTextMuted)
      }
      .padding(.horizontal, isInCard ? 16 : 18)
      .frame(height: isInCard ? 40 : 43)
      .background(isInCard ? Color.appSurface : Color.appBackground, in: .rect(cornerRadius: 10))
      .overlay {
        if !isInCard { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.appBorder) }
      }
      .contentShape(.rect(cornerRadius: 10))
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .menuIndicator(.hidden)
    .accessibilityLabel("ラベル")
    .accessibilityValue(label?.name ?? "なし")
    .frame(maxWidth: isInCard ? 160 : 240)
    .fixedSize()
    // 上下の部品の位置が動かないように、横に重ねて出す
    .overlay(alignment: .trailing) {
      statusContent
        .fixedSize()
        .alignmentGuide(.trailing) { $0[.leading] - 8 }
    }
  }

  @ViewBuilder
  private var statusContent: some View {
    switch viewModel.status {
    case .loading:
      ProgressView()
        .controlSize(.small)
    case .loaded:
      EmptyView()
    case .failed:
      Button("読み込み直す") {
        Task { await viewModel.load() }
      }
      .help("ラベルを読み込めませんでした")
    }
  }
}

#Preview("読み込み済み") {
  @Previewable @State var label: Label?
  LabelSelect(label: $label)
    .environment(LabelViewModel(status: .loaded(Label.samples)))
    .frame(width: 480, height: 120)
}

#Preview("読み込み中") {
  LabelSelect(label: .constant(nil))
    .environment(LabelViewModel(status: .loading))
    .frame(width: 480, height: 120)
}

#Preview("失敗") {
  LabelSelect(label: .constant(nil))
    .environment(LabelViewModel(status: .failed))
    .frame(width: 480, height: 120)
}
