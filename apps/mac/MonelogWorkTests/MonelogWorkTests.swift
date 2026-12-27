import Foundation
import Testing

@Test("テストが Mac アプリの中で動く")
func runsInsideApp() {
  #expect(Bundle.main.bundleURL.lastPathComponent == "MonelogWork.app")
}
