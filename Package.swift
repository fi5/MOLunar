// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MOLunar",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "MOLunarCore", targets: ["MOLunarCore"]),
        .executable(name: "MOLunar", targets: ["MOLunarApp"])
    ],
    targets: [
        .target(
            name: "MOLunarCore",
            path: "Sources/MOLunarCore"
        ),
        .executableTarget(
            name: "MOLunarApp",
            dependencies: ["MOLunarCore"],
            path: "Sources/MOLunarApp"
        ),
        .testTarget(
            name: "MOLunarCoreTests",
            dependencies: ["MOLunarCore"],
            path: "Tests/MOLunarCoreTests"
        )
    ]
)
