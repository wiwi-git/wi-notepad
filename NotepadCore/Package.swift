// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotepadCore",
    platforms: [.macOS(.v15)],
    products: [.library(name: "NotepadCore", targets: ["NotepadCore"])],
    targets: [
        .target(name: "NotepadCore"),
        .testTarget(name: "NotepadCoreTests", dependencies: ["NotepadCore"]),
    ]
)
