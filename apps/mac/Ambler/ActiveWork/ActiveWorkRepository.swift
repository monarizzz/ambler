import APIClient
import Foundation

/// 計測中の記録を API から取り、計測を API に送る
struct ActiveWorkRepository {
  let client: any APIProtocol

  /// 計測中の記録を、開始が新しい順にすべて取る
  func getActiveWorks() async throws -> [ActiveWork] {
    try await client.listActiveWorks().ok.body.json.map { activeWork in
      guard let id = UUID(uuidString: activeWork.id) else {
        throw ActiveWorkRepositoryError.invalidId
      }
      return ActiveWork(
        id: id,
        startedAt: activeWork.startedAt,
        label: activeWork.label.map { Label(id: $0.id, name: $0.name, color: $0.color) }
      )
    }
  }

  /// 計測の開始を送る
  func startActiveWork(_ activeWork: ActiveWork) async throws {
    let output = try await client.startActiveWork(
      body: .json(
        .init(
          id: activeWork.id.uuidString.lowercased(),
          startedAt: activeWork.startedAt.formatted(.iso8601WithMilliseconds),
          labelId: activeWork.label?.id
        )))

    switch output {
    // 200 は、同じ ID の計測がすでに届いているとき。409 は、届いたあとにほかの画面で終えているとき
    case .ok, .created, .conflict:
      return
    default:
      throw ActiveWorkRepositoryError.startFailed
    }
  }

  /// 計測を、作業記録として残さずに捨てる
  func deleteActiveWork(id: UUID) async throws {
    let output = try await client.deleteActiveWork(path: .init(id: id.uuidString.lowercased()))

    switch output {
    // 404 は、開始が届いていないときと、ほかの画面で終えたり捨てたりしたとき。もう無いので、捨てたのと同じに扱う
    case .noContent, .notFound:
      return
    default:
      throw ActiveWorkRepositoryError.deleteFailed
    }
  }

  /// 計測を終え、作業記録として送る。開始が届いていなければ、開始から送り直す
  func finishActiveWork(_ activeWork: ActiveWork, endedAt: Date, title: String?) async throws {
    if try await sendFinish(activeWork, endedAt: endedAt, title: title) { return }

    try await startActiveWork(activeWork)
    guard try await sendFinish(activeWork, endedAt: endedAt, title: title) else {
      throw ActiveWorkRepositoryError.finishFailed
    }
  }

  /// 計測の終了を送る。開始が届いていなければ false を返す
  private func sendFinish(
    _ activeWork: ActiveWork, endedAt: Date, title: String?
  ) async throws -> Bool {
    let output = try await client.finishActiveWork(
      path: .init(id: activeWork.id.uuidString.lowercased()),
      body: .json(
        .init(
          title: title,
          startedAt: activeWork.startedAt.formatted(.iso8601WithMilliseconds),
          endedAt: endedAt.formatted(.iso8601WithMilliseconds),
          labelId: activeWork.label?.id
        )))

    switch output {
    // 200 は、同じ ID の作業記録がすでに届いているとき
    case .ok, .created:
      return true
    case .notFound:
      return false
    default:
      throw ActiveWorkRepositoryError.finishFailed
    }
  }
}

enum ActiveWorkRepositoryError: Error {
  case invalidId
  case startFailed
  case finishFailed
  case deleteFailed
}

extension FormatStyle where Self == Date.ISO8601FormatStyle {
  fileprivate static var iso8601WithMilliseconds: Self { .init(includingFractionalSeconds: true) }
}
