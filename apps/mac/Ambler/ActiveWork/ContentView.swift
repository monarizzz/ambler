import SwiftUI

struct ContentView: View {
  @Environment(ActiveWorkViewModel.self) private var viewModel
  @Environment(LoginViewModel.self) private var loginViewModel

  var body: some View {
    VStack {
      switch viewModel.status {
      case .notStarted:
        if loginViewModel.shouldLogIn {
          LoginContent(viewModel: loginViewModel)
        } else {
          NotStartedContent(
            isResumeFailed: viewModel.isResumeFailed,
            onStart: { label in Task { await viewModel.start(label: label) } },
            onResume: { Task { await viewModel.resume() } }
          )
        }
      case .doing(let activeWork):
        LoginNotice(viewModel: loginViewModel)
        DoingContent(
          activeWork: activeWork,
          isDiscarding: viewModel.isDiscarding,
          // ログインが切れて捨てられなかったときは、ログインの 1 行だけを出す
          isDiscardFailed: viewModel.isDiscardFailed && !loginViewModel.shouldLogIn,
          onStop: viewModel.stop,
          onDiscard: { Task { await viewModel.discard() } }
        )
      case .stopped(let activeWork, let endedAt):
        StoppedContent(
          startedAt: Binding(get: { activeWork.startedAt }, set: viewModel.updateStartedAt),
          endedAt: Binding(get: { endedAt }, set: viewModel.updateEndedAt),
          label: Binding(get: { activeWork.label }, set: viewModel.updateLabel),
          isDiscarding: viewModel.isDiscarding,
          isDiscardFailed: viewModel.isDiscardFailed,
          isTimeRangeInvalid: viewModel.isTimeRangeInvalid,
          onSubmit: { title in Task { await viewModel.submit(title: title) } },
          onDiscard: { Task { await viewModel.discard() } }
        )
      }
      SendNotice(
        status: viewModel.sendStatus,
        shouldLogIn: loginViewModel.shouldLogIn,
        onDismiss: viewModel.dismissSent
      )
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
    .environment(ActiveWorkViewModel())
    .environment(LoginViewModel())
    .environment(LabelViewModel(status: .loaded(Label.samples)))
}
