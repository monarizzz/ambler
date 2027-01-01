import Foundation

/// API にまだ届いていない計測
struct UnsentWork: Codable, Equatable, Identifiable {
  /// 計測を終えたときの内容
  struct Finish: Codable, Equatable {
    let endedAt: Date
    /// 一言
    let title: String?
  }

  let activeWork: ActiveWork
  /// まだ終えていなければ nil
  let finish: Finish?

  var id: UUID { activeWork.id }
}
