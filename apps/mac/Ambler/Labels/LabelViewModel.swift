import APIClient
import Observation

/// ラベルの一覧の状態。どの画面のラベル選びでも同じ一覧を使うため、画面の外に 1 つだけ置く
@Observable
final class LabelViewModel {
  enum Status: Equatable {
    case loading
    case loaded([Label])
    case failed
  }

  private(set) var status: Status
  private let repository: LabelRepository

  init(
    repository: LabelRepository = LabelRepository(client: Client.current()),
    status: Status = .loading
  ) {
    self.repository = repository
    self.status = status
  }

  /// 選べるラベル。読み込めていなければ空
  var labels: [Label] {
    guard case .loaded(let labels) = status else { return [] }
    return labels
  }

  /// ラベルの一覧を読み込む。失敗したあとに呼ぶと、読み込み直す
  func load() async {
    status = .loading
    do {
      status = .loaded(try await repository.getLabels())
    } catch {
      status = .failed
    }
  }
}
