// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "clipboard-fix",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "clipboard-fix", path: "Sources")
    ]
)
