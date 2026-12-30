import Foundation
import Testing

@testable import Ambler

@MainActor
struct ActiveWorkViewModelTests {
  @Test("始める前は、開始時刻が無い")
  func hasNoStartedAtBeforeStart() {
    let activeWork = ActiveWorkViewModel()

    #expect(activeWork.startedAt == nil)
  }

  @Test("始めると、そのときの時刻が開始時刻になる")
  func setsStartedAtOnStart() throws {
    let activeWork = ActiveWorkViewModel()

    let before = Date()
    activeWork.start()
    let after = Date()

    let startedAt = try #require(activeWork.startedAt)
    #expect(before <= startedAt && startedAt <= after)
  }
}
