// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "DogPet",
    platforms: [.macOS(.v12)],
    targets: [
        .target(name: "DogPetCore"),
        .executableTarget(name: "DogPet", dependencies: ["DogPetCore"]),
        .testTarget(name: "DogPetCoreTests", dependencies: ["DogPetCore"]),
    ]
)
