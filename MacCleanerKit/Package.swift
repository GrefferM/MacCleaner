// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacCleanerKit",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "MacCleanerKit", targets: ["Core"])
    ],
    targets: [
        .target(name: "Core"),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
    ]
)
