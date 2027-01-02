import SwiftUI

/// 今の時刻。画面の右上に出す
struct CurrentTime: View {
  var body: some View {
    TimelineView(.everyMinute) { context in
      Text(context.date, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        .font(.system(size: 22, weight: .medium))
        .monospacedDigit()
        .foregroundStyle(Color.appTextMuted)
    }
  }
}

#Preview {
  CurrentTime()
    .frame(width: 480, height: 120)
}
