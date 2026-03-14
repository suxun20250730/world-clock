// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "apple-world-clock",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "apple-world-clock",
            targets: ["apple-world-clock"]
        ),
        .executable(
            name: "WorldClockApp",
            targets: ["WorldClockApp"]
        ),
    ],
    targets: [
        .target(
            name: "apple-world-clock"
        ),
        .executableTarget(
            name: "WorldClockApp",
            dependencies: ["apple-world-clock"]
        ),
        .testTarget(
            name: "apple-world-clockTests",
            dependencies: ["apple-world-clock"]
        ),
    ]
)
