// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WordBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "WordBar", path: "Sources/WordBar")
    ]
)
