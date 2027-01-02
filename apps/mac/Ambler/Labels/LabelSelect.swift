import SwiftUI

/// ラベル選び。読み込み中や失敗のときも、「なし」のまま先に進める
struct LabelSelect: View {
  @Environment(LabelViewModel.self) private var viewModel
  /// 選択中のラベル
  @Binding var label: Label?
  /// 枠で囲んだ中に置くとき。線の代わりに薄い色で塗り、読み込みの状態も中に出す
  var isInCard = false
  /// 名前の幅の上限。超えたら省略する
  var maxNameWidth: CGFloat = 240

  var body: some View {
    Menu {
      if isInCard, viewModel.status == .failed {
        Button("ラベルを読み込み直す", systemImage: "arrow.clockwise", action: load)
      }
      Picker("ラベル", selection: selectedId) {
        Text("なし").tag(nil as String?)
        ForEach(viewModel.labels) { label in
          Text(label.name).tag(label.id as String?)
        }
      }
      .pickerStyle(.inline)
      .labelsHidden()
    } label: {
      HStack(spacing: 10) {
        LabelName(label: label, maxWidth: maxNameWidth)
        Image(
          systemName: isInCard && viewModel.status == .failed
            ? "exclamationmark.triangle" : "chevron.down"
        )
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
    .fixedSize()
    .help(isInCard && viewModel.status == .failed ? "ラベルを読み込めませんでした" : "")
    // 上下の部品の位置が動かないように、横に重ねて出す。枠の中では隣の時刻に重なるので出さない
    .overlay(alignment: .trailing) {
      if !isInCard {
        statusContent
          .fixedSize()
          .alignmentGuide(.trailing) { $0[.leading] - 8 }
      }
    }
  }

  /// 色を持つ前に手元に残したラベルでも選択中だと分かるように、ID で見分ける
  private var selectedId: Binding<String?> {
    Binding(
      get: { label?.id },
      set: { id in label = viewModel.labels.first { $0.id == id } }
    )
  }

  private func load() {
    Task { await viewModel.load() }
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
      Button("読み込み直す", action: load)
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
