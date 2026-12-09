// swift-tools-version: 6.2
// Codable content models and the hashed content pack loader.
import PackageDescription

let package = Package(
    name: "UsoolContent",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolContent", targets: ["UsoolContent"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolContent",
            dependencies: []
        ),
        .testTarget(
            name: "UsoolContentTests",
            dependencies: ["UsoolContent"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
