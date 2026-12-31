import Testing

@testable import Ambler

struct LabelViewModelTests {
  private let okRepository = LabelRepository.stub(
    status: .ok, body: #"[{"id": "1", "name": "開発", "color": "blue"}]"#)
  private let failingRepository = LabelRepository.stub(
    status: .unauthorized,
    body: #"{"error": {"code": "UNAUTHORIZED", "message": "認証が必要です", "fields": {}}}"#)

  @Test("最初は読み込み中で、選べるラベルが無い")
  func isLoadingAtFirst() {
    let viewModel = LabelViewModel(repository: okRepository)

    #expect(viewModel.status == .loading)
    #expect(viewModel.labels.isEmpty)
  }

  @Test("読み込むと、API のラベルを選べる")
  func loadsLabels() async {
    let viewModel = LabelViewModel(repository: okRepository)

    await viewModel.load()

    #expect(viewModel.labels == [Label(id: "1", name: "開発")])
  }

  @Test("読み込めないと失敗になり、選べるラベルが無い")
  func failsToLoad() async {
    let viewModel = LabelViewModel(repository: failingRepository)

    await viewModel.load()

    #expect(viewModel.status == .failed)
    #expect(viewModel.labels.isEmpty)
  }

  @Test("失敗のあとに読み込み直すと、API のラベルを選べる")
  func reloadsAfterFailure() async {
    let viewModel = LabelViewModel(repository: okRepository, status: .failed)

    await viewModel.load()

    #expect(viewModel.labels == [Label(id: "1", name: "開発")])
  }
}
