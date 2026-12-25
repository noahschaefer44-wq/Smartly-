// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SmartlyCore",
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [.library(name: "SmartlyCore", targets: ["SmartlyCore"])],
    targets: [
        .target(name: "SmartlyCore"),
        .executableTarget(name: "pruefe", dependencies: ["SmartlyCore"]),
        .testTarget(name: "SmartlyCoreTests", dependencies: ["SmartlyCore"]),
    ],
    swiftLanguageModes: [.v5]
)
