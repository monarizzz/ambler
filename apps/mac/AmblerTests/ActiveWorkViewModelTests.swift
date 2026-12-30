import Foundation
import Testing

@testable import Ambler

@MainActor
struct ActiveWorkViewModelTests {
  @Test("始める前は、計測中の記録が無い")
  func hasNoActiveWorkBeforeStart() {
    let viewModel = ActiveWorkViewModel()

    #expect(viewModel.activeWork == nil)
  }

  @Test("始めると、そのときの時刻が開始時刻になる")
  func setsStartedAtOnStart() throws {
    let viewModel = ActiveWorkViewModel()

    let before = Date()
    viewModel.start(label: nil)
    let after = Date()

    let activeWork = try #require(viewModel.activeWork)
    #expect(before <= activeWork.startedAt && activeWork.startedAt <= after)
  }

  @Test("ラベルを選んで始めると、計測中の記録にそのラベルが付く")
  func setsLabelOnStart() throws {
    let viewModel = ActiveWorkViewModel()
    let label = Label(id: "1", name: "開発")

    viewModel.start(label: label)

    let activeWork = try #require(viewModel.activeWork)
    #expect(activeWork.label == label)
  }

  @Test("ラベルを選ばずに始めると、計測中の記録にラベルが付かない")
  func hasNoLabelWhenStartedWithoutLabel() throws {
    let viewModel = ActiveWorkViewModel()

    viewModel.start(label: nil)

    let activeWork = try #require(viewModel.activeWork)
    #expect(activeWork.label == nil)
  }
}
