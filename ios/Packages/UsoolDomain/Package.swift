// swift-tools-version: 6.2
// Pure Swift domain logic. Imports only Foundation; now, Calendar and TimeZone are parameters.
import PackageDescription

// ST-1: zero warnings in UsoolDomain, UsoolDesign and UsoolUI.
let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "UsoolDomain",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "UsoolDomain", targets: ["UsoolDomain"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "UsoolDomain",
            dependencies: [],
            swiftSettings: strict
        ),
        .testTarget(
            name: "UsoolDomainTests",
            dependencies: ["UsoolDomain"],
            swiftSettings: strict
        ),
    ]
)
