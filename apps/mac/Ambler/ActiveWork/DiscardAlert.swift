import SwiftUI

extension View {
  /// 計測を捨てる前に確かめるダイアログ
  /// - Parameter message: 捨てると何が残らないか
  func discardAlert(
    isPresented: Binding<Bool>, message: String, onDiscard: @escaping () -> Void
  ) -> some View {
    alert("この記録を破棄しますか？", isPresented: isPresented) {
      Button("残す", role: .cancel) {}
      Button("捨てる", role: .destructive, action: onDiscard)
    } message: {
      Text(message)
    }
  }
}
