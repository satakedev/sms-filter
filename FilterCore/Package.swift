// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FilterCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "FilterCore", targets: ["FilterCore"])
    ],
    targets: [
        .target(name: "FilterCore"),
        .testTarget(name: "FilterCoreTests", dependencies: ["FilterCore"]),
    ]
)
