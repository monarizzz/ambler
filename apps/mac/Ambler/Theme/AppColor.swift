import AppKit
import SwiftUI

/// `design/app.fig` の変数と同じ色。ライトとダークで切り替わる
extension Color {
  static let appBackground = Color(light: 0xFFFFFF, dark: 0x212225)
  static let appText = Color(light: 0x1F2328, dark: 0xEDEEF0)
  static let appTextMuted = Color(light: 0x6B7280, dark: 0xB0B4BA)
  static let appBorder = Color(light: 0xE5E7EB, dark: 0x43484E)
  static let appSurface = Color(light: 0xF3F4F6, dark: 0x2E3135)
  static let appPrimary = Color(light: 0x1F2328, dark: 0xEDEEF0)
  static let appOnPrimary = Color(light: 0xFFFFFF, dark: 0x111113)
  static let appLabelGray = Color(light: 0x8E8E93, dark: 0x8E8E93)

  private init(light: Int, dark: Int) {
    self.init(
      nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return NSColor(Color(rgb: isDark ? dark : light))
      })
  }

  /// `#rrggbb` の形でなければ nil を返す
  init?(hex: String) {
    guard hex.count == 7, hex.hasPrefix("#"), let rgb = Int(hex.dropFirst(), radix: 16) else {
      return nil
    }
    self.init(rgb: rgb)
  }

  nonisolated private init(rgb: Int) {
    self.init(
      .sRGB, red: Double(rgb >> 16 & 0xFF) / 255, green: Double(rgb >> 8 & 0xFF) / 255,
      blue: Double(rgb & 0xFF) / 255)
  }
}
