import APIClient

/// ラベルを API から取る
struct LabelRepository {
  let client: any APIProtocol

  /// ラベルを作成順にすべて取る
  func getLabels() async throws -> [Label] {
    let labels = try await client.listLabels().ok.body.json
    return labels.map { Label(id: $0.id, name: $0.name, color: $0.color) }
  }
}
