// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Devyard",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "Devyard",
            path: "Sources/Devyard"
        )
    ]
)
