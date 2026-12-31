// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "Pawmenade",
    platforms: [.macOS(.v12)],
    targets: [
        .target(name: "PawmenadeCore"),
        .executableTarget(name: "Pawmenade", dependencies: ["PawmenadeCore"]),
        .testTarget(name: "PawmenadeCoreTests", dependencies: ["PawmenadeCore"]),
    ]
)
