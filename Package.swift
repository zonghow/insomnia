// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "StayAwake",
    platforms: [
        .macOS(.v12),
    ],
    products: [
        .executable(
            name: "StayAwake",
            targets: ["StayAwake"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "StayAwake"
        ),
        .testTarget(
            name: "StayAwakeTests",
            dependencies: ["StayAwake"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
