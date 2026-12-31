import APIClient
import Foundation
import Testing

@Test("openapi.json から生成した型で、API のラベルを読み取れる")
func decodesLabel() throws {
  let json = Data(##"{"id":"1","name":"開発","color":"#ff0000"}"##.utf8)

  let label = try JSONDecoder().decode(Components.Schemas.Label.self, from: json)

  #expect(label.name == "開発")
}
