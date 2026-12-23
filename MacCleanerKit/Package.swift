// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MacCleanerKit",
    defaultLocalization: "uk",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "MacCleanerKit", targets: ["Core", "Inventory", "ScannerDisk", "ScannerBackground", "ScannerInstalled", "ScannerLeftovers", "ScannerSystem", "ScannerMemory", "Cleanup", "Storage", "Monitor"])
    ],
    targets: [
        .target(name: "Core", resources: [.process("Localizable.xcstrings")]),
        .target(name: "ScannerDisk", dependencies: ["Core"], resources: [.process("Localizable.xcstrings")]),
        .target(name: "Cleanup", dependencies: ["Core"]),
        .target(name: "Storage", dependencies: ["Core"]),
        .target(name: "Monitor", dependencies: ["Core"]),
        .target(name: "Inventory", dependencies: ["Core"]),
        .target(name: "ScannerBackground", dependencies: ["Core"], resources: [.process("Localizable.xcstrings")]),
        .target(name: "ScannerSystem", dependencies: ["Core"], resources: [.process("Localizable.xcstrings")]),
        .target(
            name: "ScannerMemory",
            dependencies: ["Core", "Monitor"],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: "ScannerLeftovers",
            dependencies: ["Core", "Inventory"],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(
            name: "ScannerInstalled",
            dependencies: ["Core", "Inventory"],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(name: "TestSupport", dependencies: ["Core"], path: "Tests/TestSupport"),
        .testTarget(name: "CoreTests", dependencies: ["Core", "TestSupport"]),
        .testTarget(name: "CleanupTests", dependencies: ["Cleanup", "TestSupport"]),
        .testTarget(name: "StorageTests", dependencies: ["Storage", "TestSupport"]),
        .testTarget(name: "MonitorTests", dependencies: ["Monitor", "TestSupport"]),
        .testTarget(
            name: "ScannerBackgroundTests",
            dependencies: ["ScannerBackground", "TestSupport"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(name: "ScannerMemoryTests", dependencies: ["ScannerMemory", "TestSupport"]),
        .testTarget(name: "ScannerSystemTests", dependencies: ["ScannerSystem", "TestSupport"]),
        .testTarget(name: "ScannerLeftoversTests", dependencies: ["ScannerLeftovers", "Inventory", "TestSupport"]),
        .testTarget(
            name: "ScannerInstalledTests",
            dependencies: ["ScannerInstalled", "Inventory", "TestSupport"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "ScannerDiskTests",
            dependencies: ["ScannerDisk", "TestSupport"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
