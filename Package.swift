// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacSettingsUI",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "MacSettingsUI", targets: ["MacSettingsUI"])
    ],
    targets: [
        .target(name: "MacSettingsUI"),
        .testTarget(name: "MacSettingsUITests", dependencies: ["MacSettingsUI"])
    ]
)
