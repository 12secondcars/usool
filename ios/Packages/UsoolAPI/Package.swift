// swift-tools-version: 6.2
// URLSession client for the Usool FastAPI server, generated from openapi.json.
import PackageDescription

let package = Package(
    name: "UsoolAPI",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolAPI", targets: ["UsoolAPI"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolAPI",
            dependencies: []
        ),
        .testTarget(
            name: "UsoolAPITests",
            dependencies: ["UsoolAPI"]
        ),
    ]
)
