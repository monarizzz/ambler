/// 作業記録に付けるラベル
struct Label: Codable, Identifiable, Hashable {
  let id: String
  let name: String
  /// `#rrggbb` の色。色を持つ前に手元に残した計測のラベルには無い
  var color: String?
}

extension Label {
  /// プレビューで使うラベル
  static let samples = [
    Label(id: "1", name: "開発", color: "#3b82f6"),
    Label(id: "2", name: "勉強", color: "#10b981"),
    Label(id: "3", name: "その他", color: "#8e8e93"),
  ]
}
