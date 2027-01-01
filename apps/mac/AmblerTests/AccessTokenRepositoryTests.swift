import Foundation
import Testing

@testable import Ambler

final class AccessTokenRepositoryTests {
  /// 本物のトークンに触れないように、テストごとに別の名前で保存する
  private let tokensRepository = LoginTokensRepository(
    service: "me.monelog.ambler.tests.\(UUID().uuidString)", environment: .stg)
  private var refreshed: [LoginTokens] = []

  isolated deinit {
    try? tokensRepository.delete()
  }

  /// - Parameter expiresIn: 期限までの秒数
  private func tokens(_ number: Int, expiresIn: TimeInterval) -> LoginTokens {
    LoginTokens(
      clientId: "client-1", accessToken: "access-\(number)", refreshToken: "refresh-\(number)",
      expiresAt: Date(
        timeIntervalSince1970: (Date().timeIntervalSince1970 + expiresIn).rounded()))
  }

  @Test("期限まで余裕があれば、更新せずに保存したものを返す")
  func returnsSavedToken() async throws {
    try tokensRepository.save(tokens(1, expiresIn: 120))
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) { [self] in
      refreshed.append($0)
      return $0
    }

    #expect(try await repository.getAccessToken() == "access-1")
    #expect(refreshed.isEmpty)
  }

  @Test("期限が近いか切れていれば、更新して保存し直す", arguments: [30, -3600])
  func refreshesToken(expiresIn: TimeInterval) async throws {
    let old = tokens(1, expiresIn: expiresIn)
    let new = tokens(2, expiresIn: 900)
    try tokensRepository.save(old)
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) { [self] in
      refreshed.append($0)
      return new
    }

    #expect(try await repository.getAccessToken() == "access-2")
    #expect(refreshed == [old])
    #expect(tokensRepository.getTokens() == new)
  }

  @Test("呼び出しが重なっても、更新は 1 回だけ")
  func refreshesOnce() async throws {
    let new = tokens(2, expiresIn: 900)
    try tokensRepository.save(tokens(1, expiresIn: 0))
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) { [self] in
      refreshed.append($0)
      try await Task.sleep(for: .milliseconds(100))
      return new
    }

    async let first = repository.getAccessToken()
    async let second = repository.getAccessToken()

    #expect(try await [first, second] == ["access-2", "access-2"])
    #expect(refreshed.count == 1)
  }

  @Test("更新できなければエラーになり、保存したトークンは残す。次の呼び出しで更新し直す")
  func keepsTokensWhenRefreshFails() async throws {
    let old = tokens(1, expiresIn: 0)
    let new = tokens(2, expiresIn: 900)
    try tokensRepository.save(old)
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) { [self] in
      refreshed.append($0)
      if refreshed.count == 1 { throw LoginError.unexpectedResponse }
      return new
    }

    await #expect(throws: LoginError.unexpectedResponse) { try await repository.getAccessToken() }
    #expect(tokensRepository.getTokens() == old)
    #expect(try await repository.getAccessToken() == "access-2")
  }

  @Test("更新の間にログインし直したら、ログインで受け取ったトークンを使う")
  func keepsTokensFromNewLogin() async throws {
    let loggedIn = tokens(3, expiresIn: 900)
    let new = tokens(2, expiresIn: 900)
    try tokensRepository.save(tokens(1, expiresIn: 0))
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) {
      [tokensRepository] _ in
      try tokensRepository.save(loggedIn)
      return new
    }

    #expect(try await repository.getAccessToken() == "access-3")
    #expect(tokensRepository.getTokens() == loggedIn)
  }

  @Test("ログインしていなければ、更新せずに nil を返す")
  func returnsNilWithoutTokens() async throws {
    let repository = AccessTokenRepository(tokensRepository: tokensRepository) { [self] in
      refreshed.append($0)
      return $0
    }

    #expect(try await repository.getAccessToken() == nil)
    #expect(refreshed.isEmpty)
  }
}
