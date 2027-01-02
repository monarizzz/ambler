import Foundation
import Testing

@testable import Ambler

final class LoginViewModelTests {
  /// 本物のトークンに触れないように、テストごとに別の名前で保存する
  private let tokensRepository = LoginTokensRepository(
    service: "me.monelog.ambler.tests.\(UUID().uuidString)")
  private let tokens = LoginTokens(accessToken: "access-1")

  isolated deinit {
    try? tokensRepository.delete()
  }

  @Test("ログインすると、受け取ったトークンを持つ")
  func logsIn() async {
    let viewModel = LoginViewModel(
      getTokens: { [tokens] in tokens }, tokensRepository: tokensRepository)

    await viewModel.login()

    #expect(viewModel.status == .loggedIn(tokens))
  }

  @Test("アプリを開き直しても、保存したトークンでログイン済みになる")
  func loadsSavedTokens() async {
    await LoginViewModel(
      getTokens: { [tokens] in tokens }, tokensRepository: tokensRepository
    ).login()

    let reopened = LoginViewModel(
      getTokens: { throw LoginError.denied }, tokensRepository: tokensRepository)
    reopened.loadSavedTokens()

    #expect(reopened.status == .loggedIn(tokens))
    #expect(!reopened.shouldLogIn)
    #expect(reopened.hasLoggedIn)
  }

  @Test("保存したトークンがなければ、ログイン前のまま、ログインを求める")
  func staysLoggedOutWithoutSavedTokens() {
    let viewModel = LoginViewModel(
      getTokens: { throw LoginError.denied }, tokensRepository: tokensRepository)

    viewModel.loadSavedTokens()

    #expect(viewModel.status == .loggedOut)
    #expect(viewModel.shouldLogIn)
    #expect(!viewModel.hasLoggedIn)
  }

  @Test("ログインできないと失敗になり、知らせを閉じるとログイン前に戻る")
  func failsToLogIn() async {
    let viewModel = LoginViewModel(
      getTokens: { throw LoginError.denied }, tokensRepository: tokensRepository)

    await viewModel.login()
    #expect(viewModel.status == .failed)

    viewModel.dismissFailure()
    #expect(viewModel.status == .loggedOut)
  }

  @Test("ログインが切れたあとは、ログインし直せるまでログインを求める")
  func requiresLoginUntilLoggedIn() async {
    var isDenied = true
    let viewModel = LoginViewModel(
      getTokens: { [tokens] in
        if isDenied { throw LoginError.denied }
        return tokens
      }, tokensRepository: tokensRepository)

    viewModel.requireLogin()
    await viewModel.login()
    #expect(viewModel.shouldLogIn)

    isDenied = false
    await viewModel.login()
    #expect(!viewModel.shouldLogIn)
  }

  @Test("初めてのログインに失敗してもログインしたことがないままで、ログインすると、切れたあとも、したことがあると分かる")
  func remembersFirstLogin() async {
    var isDenied = true
    let viewModel = LoginViewModel(
      getTokens: { [tokens] in
        if isDenied { throw LoginError.denied }
        return tokens
      }, tokensRepository: tokensRepository)
    viewModel.loadSavedTokens()

    await viewModel.login()
    #expect(!viewModel.hasLoggedIn)

    isDenied = false
    await viewModel.login()
    viewModel.requireLogin()
    #expect(viewModel.hasLoggedIn)
  }

  @Test("ログインの途中で始め直すと、前のログインの失敗は出ない")
  func restartsLogin() async {
    var count = 0
    let viewModel = LoginViewModel(
      getTokens: { [tokens] in
        count += 1
        if count == 1 { try await Task.sleep(for: .seconds(60)) }
        return tokens
      }, tokensRepository: tokensRepository)

    let first = Task { await viewModel.login() }
    while count == 0 { await Task.yield() }
    await viewModel.login()
    await first.value

    #expect(viewModel.status == .loggedIn(tokens))
  }
}
