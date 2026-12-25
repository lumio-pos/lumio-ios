// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LumioKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LumioDesignSystem", targets: ["LumioDesignSystem"])
    ],
    targets: [
        .target(name: "LumioDesignSystem", resources: [.process("Resources")]),
        .testTarget(name: "LumioDesignSystemTests", dependencies: ["LumioDesignSystem"]),
    ]
)
