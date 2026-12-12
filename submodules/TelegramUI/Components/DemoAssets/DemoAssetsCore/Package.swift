// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DemoAssetsCore",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "DemoAssetsCore", targets: ["DemoAssetsCore"]),
    ],
    targets: [
        .target(name: "DemoAssetsCore", path: "Sources", swiftSettings: [.unsafeFlags(["-warnings-as-errors"])]),
        .testTarget(name: "DemoAssetsCoreTests", dependencies: ["DemoAssetsCore"], path: "Tests"),
    ]
)
