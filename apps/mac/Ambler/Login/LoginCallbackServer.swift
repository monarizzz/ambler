import Foundation
import Network

/// ログインの間だけ 127.0.0.1 で待ち受け、ブラウザから戻ってきた URL を受け取る
final class LoginCallbackServer {
  /// 戻ってきた URL。stop() を呼ぶと終わる
  let callbacks: AsyncStream<URL>
  private let continuation: AsyncStream<URL>.Continuation
  private let listener: NWListener
  /// 1 行目が終わらないまま送られ続けても、受け取るのをやめる長さ
  private nonisolated static let maxRequestLength = 16_384

  init() throws {
    let parameters = NWParameters.tcp
    // ほかの端末からつながらないように、この Mac の中だけで待ち受ける。ポートは空いているものを使う
    parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
    listener = try NWListener(using: parameters)
    (callbacks, continuation) = AsyncStream.makeStream()
  }

  /// 待ち受けを始め、ブラウザの戻り先にする URL を返す
  func start() async throws -> URL {
    listener.newConnectionHandler = { [continuation] connection in
      connection.start(queue: .main)
      Self.receive(connection, continuation: continuation)
    }
    let (states, stateContinuation) = AsyncStream.makeStream(of: NWListener.State.self)
    listener.stateUpdateHandler = { stateContinuation.yield($0) }
    listener.start(queue: .main)

    for await state in states {
      switch state {
      case .ready:
        guard let port = listener.port else { throw LoginError.cannotListen }
        return URL(string: "http://127.0.0.1:\(port.rawValue)/callback")!
      case .failed, .cancelled:
        throw LoginError.cannotListen
      default:
        continue
      }
    }
    throw CancellationError()
  }

  func stop() {
    listener.cancel()
    continuation.finish()
  }

  private nonisolated static func receive(
    _ connection: NWConnection, received: Data = Data(),
    continuation: AsyncStream<URL>.Continuation
  ) {
    connection.receive(minimumIncompleteLength: 1, maximumLength: maxRequestLength) {
      data, _, isComplete, error in
      let received = received + (data ?? Data())
      // リクエストは分かれて届くことがあるので、1 行目が揃うまで受け取る
      let hasFirstLine = received.contains(UInt8(ascii: "\n"))
      if !hasFirstLine, !isComplete, error == nil, received.count < maxRequestLength {
        receive(connection, received: received, continuation: continuation)
        return
      }

      let request = String(decoding: received, as: UTF8.self)
      let url = hasFirstLine ? callbackURL(request: request) : nil
      let response =
        url == nil
        ? httpResponse(status: "404 Not Found", body: "Not Found")
        : httpResponse(
          status: "200 OK", body: "ログインの結果を Ambler に渡しました。この画面は閉じて大丈夫です。")
      connection.send(
        content: Data(response.utf8),
        completion: .contentProcessed { _ in
          connection.cancel()
          if let url { continuation.yield(url) }
        })
    }
  }

  /// リクエストの 1 行目（`GET /callback?code=… HTTP/1.1`）から URL を取り出す。戻り先でなければ nil
  nonisolated static func callbackURL(request: String) -> URL? {
    let words = request.prefix { !$0.isNewline }.split(separator: " ")
    guard words.count == 3, words[0] == "GET", words[1].hasPrefix("/callback?") else { return nil }
    return URL(string: "http://127.0.0.1\(words[1])")
  }

  private nonisolated static func httpResponse(status: String, body: String) -> String {
    [
      "HTTP/1.1 \(status)",
      "Content-Type: text/plain; charset=utf-8",
      "Content-Length: \(body.utf8.count)",
      "Connection: close",
      "",
      body,
    ].joined(separator: "\r\n")
  }
}
