// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Whiteboard",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Whiteboard",
            path: "Sources/Whiteboard"
        )
    ]
)
