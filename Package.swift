// swift-tools-version: 5.9
import PackageDescription

// The drawing loops run every frame; runtime exclusivity checks cost about a tenth of them.
let fast: [SwiftSetting] = [.unsafeFlags(["-enforce-exclusivity=unchecked"], .when(configuration: .release))]

let package = Package(
    name: "Catcur",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CatcurCore", swiftSettings: fast),
        .executableTarget(name: "Catcur", dependencies: ["CatcurCore"], swiftSettings: fast),
        .testTarget(
            name: "CatcurCoreTests",
            dependencies: ["CatcurCore"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
