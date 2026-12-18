// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "UnboundCore",
    defaultLocalization: "pl",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "UnboundCore",
            targets: ["UnboundCore"]
        )
    ],
    targets: [
        .target(
            name: "UnboundCore",
            path: "Sources/UnboundCore"
        ),
        .testTarget(
            name: "UnboundCoreTests",
            dependencies: ["UnboundCore"],
            path: "Tests/UnboundCoreTests"
        )
    ]
)
