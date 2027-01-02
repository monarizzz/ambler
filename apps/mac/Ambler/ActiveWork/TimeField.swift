import AppKit
import SwiftUI

/// 時刻を直す欄。標準の `DatePicker` は枠を消せないので、AppKit の部品を使う
struct TimeField: View {
  let title: String
  @Binding var date: Date
  /// 日付も出すか
  let isDateShown: Bool

  var body: some View {
    DateTextField(title: title, date: $date, isDateShown: isDateShown)
      .fixedSize()
      .padding(.horizontal, 12)
      .frame(height: 40)
      .background(Color.appSurface, in: .rect(cornerRadius: 10))
  }
}

private struct DateTextField: NSViewRepresentable {
  let title: String
  @Binding var date: Date
  let isDateShown: Bool

  func makeNSView(context: Context) -> NSDatePicker {
    let picker = NSDatePicker()
    picker.datePickerStyle = .textField
    picker.isBordered = false
    picker.isBezeled = false
    picker.drawsBackground = false
    picker.textColor = NSColor(Color.appText)
    picker.setAccessibilityLabel(title)
    picker.target = context.coordinator
    picker.action = #selector(Coordinator.changeDate)
    return picker
  }

  func updateNSView(_ picker: NSDatePicker, context: Context) {
    context.coordinator.date = $date
    picker.datePickerElements = isDateShown ? [.yearMonthDay, .hourMinute] : .hourMinute
    // 日付も出すときは、2 つの欄が枠に収まるように小さくする
    picker.font = .monospacedDigitSystemFont(ofSize: isDateShown ? 13 : 16, weight: .medium)
    picker.isEnabled = context.environment.isEnabled
    picker.dateValue = date
  }

  func makeCoordinator() -> Coordinator { Coordinator(date: $date) }

  final class Coordinator: NSObject {
    var date: Binding<Date>

    init(date: Binding<Date>) { self.date = date }

    @objc func changeDate(_ picker: NSDatePicker) {
      date.wrappedValue = picker.dateValue
      // 開始と終了が逆になる時刻は受け付けられないので、元の時刻に戻す
      picker.dateValue = date.wrappedValue
    }
  }
}

#Preview {
  @Previewable @State var date = Date()
  VStack {
    TimeField(title: "開始", date: $date, isDateShown: false)
    TimeField(title: "開始", date: $date, isDateShown: true)
  }
  .frame(width: 480, height: 160)
}
