// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MacNexusModules",
    platforms: [.macOS("15.0")],
    products: [.library(name: "MacNexusModules", targets: ["MacNexus"])],
    targets: [
        .target(name: "MacNexus", exclude: ["App/MacNexusApp.swift"]),
        .testTarget(name: "MacNexusTests", dependencies: ["MacNexus"])
    ]
)
