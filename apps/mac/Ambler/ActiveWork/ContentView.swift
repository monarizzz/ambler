import SwiftUI

struct ContentView: View {
  @Environment(ActiveWorkViewModel.self) private var viewModel

  var body: some View {
    VStack {
      switch viewModel.status {
      case .notStarted:
        NotStartedContent(onStart: viewModel.start)
      case .doing(let activeWork):
        DoingContent(activeWork: activeWork, onStop: viewModel.stop)
      case .stopped:
        StoppedContent(onSubmit: viewModel.submit)
      }
    }
    .frame(minWidth: 480, minHeight: 320)
  }
}

#Preview {
  ContentView()
    .environment(ActiveWorkViewModel())
}
