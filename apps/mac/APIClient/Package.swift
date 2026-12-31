// swift-tools-version: 6.2
import PackageDescription

// 生成したコードは、アプリの「既定で MainActor」の設定ではコンパイルできないため、別のパッケージにする
let package = Package(
  name: "APIClient",
  platforms: [.macOS("27.0")],
  products: [.library(name: "APIClient", targets: ["APIClient"])],
  dependencies: [
    .package(url: "https://github.com/apple/swift-openapi-generator", from: "1.14.4"),
    .package(url: "https://github.com/apple/swift-openapi-runtime", from: "1.13.4"),
  ],
  targets: [
    .target(
      name: "APIClient",
      dependencies: [.product(name: "OpenAPIRuntime", package: "swift-openapi-runtime")],
      plugins: [.plugin(name: "OpenAPIGenerator", package: "swift-openapi-generator")]
    )
  ]
)
