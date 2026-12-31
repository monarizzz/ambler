/// 作業記録に付けるラベル
struct Label: Identifiable, Hashable {
  let id: String
  let name: String
}

extension Label {
  /// API につなぐまで使用するモックデータ
  static let samples = [
    Label(id: "1", name: "開発"),
    Label(id: "2", name: "勉強"),
    Label(id: "3", name: "その他"),
  ]
}
