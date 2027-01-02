import SwiftUI

/// 入力画面
struct StoppedContent: View {
  @Binding var startedAt: Date
  @Binding var endedAt: Date
  @Binding var label: Label?
  let isDiscarding: Bool
  let isDiscardFailed: Bool
  let isTimeRangeInvalid: Bool
  let onSubmit: (String) -> Void
  let onDiscard: () -> Void

  /// 一言
  @State private var title = ""
  /// 捨てる前に確かめるダイアログを出しているか
  @State private var isDiscardAlertPresented = false
  @FocusState private var isTitleFocused: Bool

  var body: some View {
    VStack(spacing: 32) {
      card
      submitButton
    }
    .frame(width: 560)
    .disabled(isDiscarding)
    .onAppear { isTitleFocused = true }
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    Text(message ?? " ")
      .font(.system(size: 14))
      .foregroundStyle(Color.appTextMuted)
      .accessibilityHidden(message == nil)
  }

  /// 0 時をまたいだ作業は、時刻だけではどの日か分からないので、日付も出す
  private var isDateShown: Bool {
    !Calendar.current.isDate(startedAt, inSameDayAs: endedAt)
  }

  private var card: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(spacing: 12) {
        LabelSelect(label: $label, isInCard: true, maxNameWidth: isDateShown ? 90 : 200)
        Spacer(minLength: 0)
        TimeField(title: "開始", date: $startedAt, isDateShown: isDateShown)
        Text("–")
          .foregroundStyle(Color.appTextMuted)
        TimeField(title: "終了", date: $endedAt, isDateShown: isDateShown)
      }
      VStack(alignment: .leading, spacing: 8) {
        Text("何をしたか")
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(Color.appTextMuted)
          .accessibilityHidden(true)
        TextField("何をしたか", text: $title, prompt: Text(verbatim: ""))
          .textFieldStyle(.plain)
          .font(.system(size: 16))
          .foregroundStyle(Color.appText)
          .focused($isTitleFocused)
          .padding(.horizontal, 18)
          .frame(height: 56)
          .overlay {
            RoundedRectangle(cornerRadius: 10)
              .strokeBorder(
                isTitleFocused ? Color.appPrimary : Color.appBorder, lineWidth: 1.5)
          }
      }
    }
    .padding(24)
    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.appBorder) }
  }

  /// 押すと送り、▼ を押すとほかの終わり方を出す
  private var submitButton: some View {
    HStack(spacing: 2) {
      Button {
        onSubmit(title)
      } label: {
        Text("送る")
          .font(.system(size: 16, weight: .semibold))
          .frame(maxWidth: .infinity)
          .frame(height: 56)
          .background(Color.appPrimary)
          .contentShape(.rect)
      }
      Menu {
        Button("捨てる", systemImage: "trash", role: .destructive) {
          isDiscardAlertPresented = true
        }
      } label: {
        Image(systemName: "chevron.down")
          .font(.system(size: 14, weight: .semibold))
          .frame(width: 64, height: 56)
          .background(Color.appPrimary)
          .contentShape(.rect)
      }
      .menuStyle(.button)
      .menuIndicator(.hidden)
      .fixedSize()
      .accessibilityLabel("ほかの終わり方")
    }
    .buttonStyle(.plain)
    .foregroundStyle(Color.appOnPrimary)
    .clipShape(.rect(cornerRadius: 10))
    .discardAlert(
      isPresented: $isDiscardAlertPresented, message: "計測した時間と一言は残りません。",
      onDiscard: onDiscard)
  }

  private var message: String? {
    if isTimeRangeInvalid { return "開始時間は終了時間より前にしてください" }
    if isDiscardFailed { return "捨てられませんでした。もう一度お試しください" }
    return nil
  }
}

#Preview("捨てられなかった") {
  @Previewable @State var startedAt = Date(timeIntervalSinceNow: -3600)
  @Previewable @State var endedAt = Date()
  @Previewable @State var label: Label? = Label.samples[0]
  VStack {
    StoppedContent(
      startedAt: $startedAt, endedAt: $endedAt, label: $label,
      isDiscarding: false, isDiscardFailed: true, isTimeRangeInvalid: false,
      onSubmit: { _ in }, onDiscard: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}

#Preview("開始と終了が逆") {
  @Previewable @State var startedAt = Date(timeIntervalSinceNow: 3600)
  @Previewable @State var endedAt = Date()
  @Previewable @State var label: Label? = Label.samples[0]
  VStack {
    StoppedContent(
      startedAt: $startedAt, endedAt: $endedAt, label: $label,
      isDiscarding: false, isDiscardFailed: false, isTimeRangeInvalid: true,
      onSubmit: { _ in }, onDiscard: {})
  }
  .environment(LabelViewModel(status: .loaded(Label.samples)))
}
