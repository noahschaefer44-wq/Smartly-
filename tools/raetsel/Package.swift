// swift-tools-version:6.0
import PackageDescription
let package = Package(name: "raetsel", platforms: [.macOS("15.0")], dependencies: [.package(path: "../../SmartlyCore")],
                      targets: [.executableTarget(name: "raetsel", dependencies: [.product(name: "SmartlyCore", package: "SmartlyCore")], swiftSettings: [.swiftLanguageMode(.v5)])])
