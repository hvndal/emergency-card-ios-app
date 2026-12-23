// swift-tools-version: 6.0
import PackageDescription

// Pure-Swift core: no UIKit/SwiftUI. Everything here is unit-testable on macOS and Linux CI.
let package = Package(
    name: "EmergencyCore",
    platforms: [.iOS(.v18), .watchOS(.v11), .macOS(.v14)],
    products: [
        .library(name: "EmergencyCore", targets: ["EmergencyCore"]),
    ],
    targets: [
        .target(
            name: "EmergencyCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "EmergencyCoreTests",
            dependencies: ["EmergencyCore"]
        ),
    ]
)
