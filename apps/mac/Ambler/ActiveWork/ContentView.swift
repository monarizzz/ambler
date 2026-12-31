import SwiftUI

struct ContentView: View {
  @Environment(ActiveWorkViewModel.self) private var viewModel

  var body: some View {
    VStack {
      switch viewModel.status {
      case .notStarted:
        NotStartedContent(onStart: { label in Task { await viewModel.start(label: label) } })
      case .doing(let activeWork):
        DoingContent(
          activeWork: activeWork,
          isStartFailed: viewModel.isStartFailed,
          onStop: viewModel.stop
        )
      case .stopped(let activeWork, let endedAt):
        StoppedContent(
          startedAt: Binding(get: { activeWork.startedAt }, set: viewModel.updateStartedAt),
          endedAt: Binding(get: { endedAt }, set: viewModel.updateEndedAt),
          label: Binding(get: { activeWork.label }, set: viewModel.updateLabel),
          isSubmitting: viewModel.isSubmitting,
          isSubmitFailed: viewModel.isSubmitFailed,
          onSubmit: { title in Task { await viewModel.submit(title: title) } }
        )
      }
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
    .environment(ActiveWorkViewModel())
    .environment(LabelViewModel(status: .loaded(Label.samples)))
}
