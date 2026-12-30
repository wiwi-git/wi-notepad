// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotepadCore",
    platforms: [.macOS(.v15)],
    products: [.library(name: "NotepadCore", targets: ["NotepadCore", "RichTextFile"])],
    targets: [
        .target(name: "NotepadCore"),
        .target(name: "RichTextFile"),
        .testTarget(name: "NotepadCoreTests", dependencies: ["NotepadCore"]),
        .testTarget(name: "RichTextFileTests", dependencies: ["RichTextFile"]),
    ]
)
