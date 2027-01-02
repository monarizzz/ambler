import SwiftUI

/// 計測が届いていないことと、届いたことの 1 行
struct SendNotice: View {
  let status: UnsentWorkRepository.Status
  let shouldLogIn: Bool
  let onDismiss: () -> Void

  var body: some View {
    // 出たときに上の部品が動かないように、場所はいつも空けておく
    HStack(spacing: 6) {
      if status == .waiting { Image(systemName: "icloud.slash") }
      Text(message ?? " ")
    }
    .font(.system(size: 14))
    .foregroundStyle(Color.appTextMuted)
    .accessibilityHidden(message == nil)
    .task(id: status) {
      guard status == .sent else { return }
      try? await Task.sleep(for: .seconds(3))
      if !Task.isCancelled { onDismiss() }
    }
  }

  private var message: String? {
    switch status {
    case .none: nil
    case .waiting: shouldLogIn ? "ログインしたら送ります" : "つながったら送ります"
    case .sent: "✓ 送りました"
    }
  }
}

#Preview("送れていない") {
  SendNotice(status: .waiting, shouldLogIn: false, onDismiss: {})
    .frame(width: 480, height: 120)
}

#Preview("ログインが切れて送れていない") {
  SendNotice(status: .waiting, shouldLogIn: true, onDismiss: {})
    .frame(width: 480, height: 120)
}

#Preview("届いた") {
  SendNotice(status: .sent, shouldLogIn: false, onDismiss: {})
    .frame(width: 480, height: 120)
}
