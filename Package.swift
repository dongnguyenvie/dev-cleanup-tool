// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DevCleanup",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "DevCleanup",
            path: "Sources/DevCleanup",
            swiftSettings: [
                .unsafeFlags(["-strict-concurrency=complete"])
            ]
        )
    ]
)
