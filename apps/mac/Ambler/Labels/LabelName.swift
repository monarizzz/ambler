import SwiftUI

/// ラベルの色と名前。ラベルが無ければ「ラベルなし」と出す
struct LabelName: View {
  let label: Label?

  var body: some View {
    HStack(spacing: 10) {
      if let label {
        Circle()
          .fill(label.color.flatMap(Color.init(hex:)) ?? .appLabelGray)
          .frame(width: 10, height: 10)
      }
      Text(label?.name ?? "ラベルなし")
        .foregroundStyle(label == nil ? Color.appTextMuted : Color.appText)
        .lineLimit(1)
    }
    .font(.system(size: 16, weight: .medium))
  }
}

#Preview {
  VStack {
    LabelName(label: Label.samples[0])
    LabelName(label: nil)
  }
  .frame(width: 480, height: 120)
}
