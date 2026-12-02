// swift-tools-version: 6.2
// SwiftData models, schema versions, the migration plan and repositories.
import PackageDescription

let package = Package(
    name: "UsoolData",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolData", targets: ["UsoolData"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolData",
            dependencies: []
        ),
        .testTarget(
            name: "UsoolDataTests",
            dependencies: ["UsoolData"]
        ),
    ]
)
