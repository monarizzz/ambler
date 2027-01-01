import Foundation
import Testing

@testable import Ambler

final class LoginTokensRepositoryTests {
  /// 本物のトークンに触れないように、テストごとに別の名前で保存する
  private let repository = LoginTokensRepository(
    service: "me.monelog.ambler.tests.\(UUID().uuidString)", environment: .stg)

  isolated deinit {
    try? repository.delete()
  }

  private func tokens(_ number: Int) -> LoginTokens {
    LoginTokens(accessToken: "access-\(number)")
  }

  @Test("保存したトークンを読み出せる")
  func getsSavedTokens() throws {
    try repository.save(tokens(1))

    #expect(repository.getTokens() == tokens(1))
  }

  @Test("もう一度保存すると、新しいトークンに置き換わる")
  func replacesTokens() throws {
    try repository.save(tokens(1))
    try repository.save(tokens(2))

    #expect(repository.getTokens() == tokens(2))
  }

  @Test("ほかの接続先のトークンは読み出さない")
  func separatesTokensByEnvironment() throws {
    try repository.save(tokens(1))

    let production = LoginTokensRepository(service: repository.service, environment: .production)

    #expect(production.getTokens() == nil)
  }

  @Test("保存していないときと消したあとは、nil になる")
  func returnsNilWithoutTokens() throws {
    #expect(repository.getTokens() == nil)

    try repository.save(tokens(1))
    try repository.delete()

    #expect(repository.getTokens() == nil)
  }
}
