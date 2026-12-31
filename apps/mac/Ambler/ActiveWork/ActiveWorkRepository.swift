import APIClient
import Foundation

/// 計測を API に送る
struct ActiveWorkRepository {
  let client: any APIProtocol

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
    // 200 は、同じ ID の計測がすでに届いているとき
    case .ok, .created:
      return
    default:
      throw ActiveWorkRepositoryError.startFailed
    }
  }
}

enum ActiveWorkRepositoryError: Error {
  case startFailed
}

extension FormatStyle where Self == Date.ISO8601FormatStyle {
  fileprivate static var iso8601WithMilliseconds: Self { .init(includingFractionalSeconds: true) }
}
