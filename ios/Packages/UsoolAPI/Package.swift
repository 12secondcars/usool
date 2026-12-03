// swift-tools-version: 6.2
// URLSession client for the Usool FastAPI server, generated from openapi.json.
// The Swift OpenAPI runtime and HTTP Types are vendored unchanged as local targets
// (ADR 020, Vendor/VENDORED.md). They are not products, so no other package can import them.
import PackageDescription

let package = Package(
    name: "UsoolAPI",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "UsoolAPI", targets: ["UsoolAPI"]),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "HTTPTypes",
            path: "Vendor/HTTPTypes",
            exclude: ["LICENSE.txt", "NOTICE.txt"]
        ),
        .target(
            name: "OpenAPIRuntime",
            dependencies: ["HTTPTypes"],
            path: "Vendor/OpenAPIRuntime",
            exclude: ["LICENSE.txt", "NOTICE.txt"]
        ),
        .target(
            name: "UsoolAPI",
            dependencies: ["OpenAPIRuntime", "HTTPTypes"]
        ),
        .testTarget(
            name: "UsoolAPITests",
            dependencies: ["UsoolAPI"]
        ),
    ]
)

// The upstream manifests turn these on for the vendored targets; the sources rely on them.
for target in package.targets where target.name == "HTTPTypes" || target.name == "OpenAPIRuntime" {
    var settings = target.swiftSettings ?? []
    settings.append(.enableUpcomingFeature("ExistentialAny"))
    settings.append(.enableUpcomingFeature("MemberImportVisibility"))
    settings.append(.enableUpcomingFeature("InternalImportsByDefault"))
    if target.name == "HTTPTypes" {
        for version in ["1.0", "1.1", "1.2", "1.3", "1.6", "1.7"] {
            settings.append(.enableExperimentalFeature("AvailabilityMacro=HTTPTypes \(version): macOS 10.0"))
        }
    }
    target.swiftSettings = settings
}
