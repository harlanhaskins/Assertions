// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Assertions",
    platforms: [.iOS(.v17), .macOS(.v14), .visionOS(.v2), .tvOS(.v17), .watchOS(.v10)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "Assertions",
            targets: ["Assertions"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/apple/swift-collections",
            from: "1.0.0"
        )
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "Assertions",
            dependencies: [
                .product(name: "Collections", package: "swift-collections")
            ]
        ),
        .testTarget(
            name: "AssertionsTests",
            dependencies: ["Assertions"]
        ),
    ]
)
