import SwiftUI

/// 画面の中心になる操作のボタン
struct MainButtonStyle: ButtonStyle {
  enum Kind {
    /// 塗りつぶし。「はじめる」と「ログイン」
    case filled
    /// 枠線だけ。「おしまい」
    case outlined
  }

  let kind: Kind
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 18, weight: .semibold))
      .foregroundStyle(kind == .filled ? Color.appOnPrimary : Color.appText)
      .frame(width: 240, height: 58)
      .background(
        kind == .filled ? Color.appPrimary : Color.appBackground, in: .rect(cornerRadius: 10)
      )
      .overlay {
        if kind == .outlined {
          RoundedRectangle(cornerRadius: 10).strokeBorder(Color.appPrimary, lineWidth: 1.5)
        }
      }
      .contentShape(.rect(cornerRadius: 10))
      .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.8 : 1)
  }
}

extension ButtonStyle where Self == MainButtonStyle {
  static func main(_ kind: MainButtonStyle.Kind) -> MainButtonStyle { .init(kind: kind) }
}
