// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LumioKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LumioDesignSystem", targets: ["LumioDesignSystem"]),
        .library(name: "LumioNetwork", targets: ["LumioNetwork"]),
    ],
    targets: [
        .target(name: "LumioDesignSystem", resources: [.process("Resources")]),
        .target(name: "LumioNetwork"),
        .testTarget(name: "LumioDesignSystemTests", dependencies: ["LumioDesignSystem"]),
        .testTarget(name: "LumioNetworkTests", dependencies: ["LumioNetwork"]),
    ]
)
