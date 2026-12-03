// swift-tools-version: 6.2
// Tool-only package (ADR 020 item 3). It exists to pin the Swift OpenAPI Generator
// for `make openapi`. Nothing in the app links it, and it lives outside ios/Packages.
import PackageDescription

let package = Package(
    name: "usool-openapi-tool",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/apple/swift-openapi-generator", exact: "1.14.4"),
    ],
    targets: []
)
