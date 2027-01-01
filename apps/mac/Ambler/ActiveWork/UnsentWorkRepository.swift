import Foundation
import Observation
import os

/// 計測を API に送る。届くまでは手元のファイルにも残し、送れなかったら送り直す
@Observable
final class UnsentWorkRepository {
  enum Status: Equatable {
    /// 知らせることが無い
    case none
    /// 送れなかったので、次に送り直すのを待っている
    case waiting
    /// 終えた計測か、送れなかった計測が届いた
    case sent
  }

  private(set) var status: Status = .none
  /// まだ届いていない計測。古い順
  private(set) var unsentWorks: [UnsentWork]
  private let activeWorkRepository: ActiveWorkRepository
  private let fileURL: URL
  /// 送っている途中の処理
  private var sendTask: Task<Void, Never>?
  /// 送っている途中で、もう一度送るように頼まれたか
  private var shouldSendAgain = false
  /// 捨てる途中なので、送らない計測の ID
  private var heldId: UUID?

  /// - Parameter fileURL: 残しておくファイル。読むのはここで 1 回だけ
  init(
    activeWorkRepository: ActiveWorkRepository, fileURL: URL = UnsentWorkRepository.defaultFileURL
  ) {
    self.activeWorkRepository = activeWorkRepository
    self.fileURL = fileURL
    unsentWorks = Self.read(from: fileURL)
  }

  /// 試しの計測を本番に送らないように、接続先ごとに分ける
  static var defaultFileURL: URL {
    .applicationSupportDirectory
      .appending(path: "unsent-works-\(APIEnvironment.current.rawValue).json")
  }

  /// 計測を手元に残してから送る。同じ ID の計測が残っていれば置き換える
  func send(_ unsentWork: UnsentWork) async {
    unsentWorks.removeAll { $0.id == unsentWork.id }
    unsentWorks.append(unsentWork)
    save()
    await sendAll()
  }

  /// 残っている計測をすべて送る。同じ計測を同時に送らないように、送っている途中なら、終わってからもう一度送る
  func sendAll() async {
    if let sendTask {
      shouldSendAgain = true
      await sendTask.value
      return
    }

    let task = Task {
      repeat {
        shouldSendAgain = false
        await sendEach()
      } while shouldSendAgain
      sendTask = nil
    }
    sendTask = task
    await task.value
  }

  /// 計測を捨てる間、送らないようにする。送っている途中なら、終わるまで待つ
  func hold(id: UUID) async {
    heldId = id
    await sendTask?.value
  }

  /// 捨てた計測を、手元からも消す
  func removeHeld() {
    guard let heldId else { return }
    self.heldId = nil
    remove(id: heldId)
    if unsentWorks.isEmpty { status = .none }
  }

  /// 捨てられなかった計測を、また送れるようにする
  func releaseHeld() async {
    heldId = nil
    await sendAll()
  }

  /// 届いたことの知らせを閉じる
  func dismissSent() {
    if status == .sent { status = .none }
  }

  private func sendEach() async {
    var isFailed = false
    var isFinishSent = false

    for id in unsentWorks.map(\.id) where id != heldId {
      guard let unsentWork = unsentWorks.first(where: { $0.id == id }) else { continue }
      do {
        try await sendOne(unsentWork)
        if unsentWork.finish != nil { isFinishSent = true }
        // 開始を送っている間に終えていたら、終了はまだ届いていないので残す
        if unsentWorks.contains(unsentWork) { remove(id: id) }
      } catch {
        isFailed = true
      }
    }

    if isFailed {
      status = .waiting
    } else if unsentWorks.isEmpty, isFinishSent || status == .waiting {
      status = .sent
    }
  }

  private func sendOne(_ unsentWork: UnsentWork) async throws {
    if let finish = unsentWork.finish {
      try await activeWorkRepository.finishActiveWork(
        unsentWork.activeWork, endedAt: finish.endedAt, title: finish.title)
    } else {
      try await activeWorkRepository.startActiveWork(unsentWork.activeWork)
    }
  }

  private func remove(id: UUID) {
    unsentWorks.removeAll { $0.id == id }
    save()
  }

  /// 手元に残す。書けなくても、アプリを開いている間は送り直せるので続ける
  private func save() {
    do {
      try FileManager.default.createDirectory(
        at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(unsentWorks).write(to: fileURL, options: .atomic)
    } catch {
      Self.logger.error("送れていない計測を手元に残せませんでした: \(error)")
    }
  }

  private static func read(from fileURL: URL) -> [UnsentWork] {
    guard let data = try? Data(contentsOf: fileURL) else { return [] }
    do {
      return try JSONDecoder().decode([UnsentWork].self, from: data)
    } catch {
      logger.error("手元に残した計測を読めませんでした: \(error)")
      // 次に書くときに上書きで失わないように、よけておく
      let brokenURL = fileURL.appendingPathExtension("broken")
      try? FileManager.default.removeItem(at: brokenURL)
      try? FileManager.default.moveItem(at: fileURL, to: brokenURL)
      return []
    }
  }

  private static let logger = Logger(subsystem: "me.monelog.ambler", category: "UnsentWork")
}
