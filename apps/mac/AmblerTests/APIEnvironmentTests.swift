import Testing

@testable import Ambler

@Test(
  "開発用のビルドは、--stg を付けたときだけ stg につなぎ、本番にはつながない",
  arguments: [
    ([], .local),
    (["--stg"], .stg),
    (["--production"], .local),
  ] as [([String], APIEnvironment)])
func choosesDevelopmentEnvironment(arguments: [String], expected: APIEnvironment) {
  #expect(APIEnvironment.development(arguments: ["Ambler"] + arguments) == expected)
}
