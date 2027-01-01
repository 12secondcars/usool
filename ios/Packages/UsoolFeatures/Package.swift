// swift-tools-version: 6.2
// Feature screens and their view models.
import PackageDescription

let package = Package(
    name: "UsoolFeatures",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "UsoolFeatures", targets: ["UsoolFeatures"]),
    ],
    dependencies: [
        .package(path: "../UsoolUI"),
        .package(path: "../UsoolDomain"),
        .package(path: "../UsoolAPI"),
        .package(path: "../UsoolData"),
        .package(path: "../UsoolContent"),
        .package(path: "../UsoolPlatform"),
    ],
    targets: [
        .target(
            name: "UsoolFeatures",
            dependencies: ["UsoolUI", "UsoolDomain", "UsoolAPI", "UsoolData", "UsoolContent", "UsoolPlatform"]
        ),
        .testTarget(
            name: "UsoolFeaturesTests",
            dependencies: [
                "UsoolFeatures",
                .product(name: "UsoolAPI", package: "UsoolAPI"),
                .product(name: "UsoolContent", package: "UsoolContent"),
                .product(name: "UsoolData", package: "UsoolData"),
                .product(name: "UsoolDomain", package: "UsoolDomain"),
                .product(name: "UsoolUI", package: "UsoolUI"),
            ]
        ),
    ]
)
