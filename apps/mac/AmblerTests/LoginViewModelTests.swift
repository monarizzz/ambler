import Foundation
import Testing

@testable import Ambler

struct LoginViewModelTests {
  private let tokens = LoginTokens(
    clientId: "client-1", accessToken: "access-1", refreshToken: "refresh-1", expiresAt: Date())

  @Test("ログインすると、受け取ったトークンを持つ")
  func logsIn() async {
    let viewModel = LoginViewModel(getTokens: { tokens })

    await viewModel.login()

    #expect(viewModel.status == .loggedIn(tokens))
  }

  @Test("ログインできないと失敗になり、知らせを閉じるとログイン前に戻る")
  func failsToLogIn() async {
    let viewModel = LoginViewModel(getTokens: { throw LoginError.denied })

    await viewModel.login()
    #expect(viewModel.status == .failed)

    viewModel.dismissFailure()
    #expect(viewModel.status == .loggedOut)
  }

  @Test("ログインの途中で始め直すと、前のログインの失敗は出ない")
  func restartsLogin() async {
    var count = 0
    let viewModel = LoginViewModel(getTokens: {
      count += 1
      if count == 1 { try await Task.sleep(for: .seconds(60)) }
      return tokens
    })

    let first = Task { await viewModel.login() }
    while count == 0 { await Task.yield() }
    await viewModel.login()
    await first.value

    #expect(viewModel.status == .loggedIn(tokens))
  }
}
