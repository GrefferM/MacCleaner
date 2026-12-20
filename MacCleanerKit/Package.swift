// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MacCleanerKit",
    defaultLocalization: "uk",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "MacCleanerKit", targets: ["Core", "ScannerDisk", "ScannerBackground"])
    ],
    targets: [
        .target(name: "Core", resources: [.process("Localizable.xcstrings")]),
        .target(name: "ScannerDisk", dependencies: ["Core"], resources: [.process("Localizable.xcstrings")]),
        .target(name: "ScannerBackground", dependencies: ["Core"], resources: [.process("Localizable.xcstrings")]),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(
            name: "ScannerBackgroundTests",
            dependencies: ["ScannerBackground"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "ScannerDiskTests",
            dependencies: ["ScannerDisk"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
