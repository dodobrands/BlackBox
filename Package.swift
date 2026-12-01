// swift-tools-version:6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.
// The nonisolated(nonsending) overload of TaskLocal.withValue exists only in Swift 6.4 and newer. Older toolchains keep resolving to earlier releases.

import PackageDescription

let libraryName = "BlackBox"
let packageName = libraryName
let targetName = libraryName
let testsTargetName = targetName + "Tests"

let exampleModuleName = "ExampleModule"

let package = Package(
    name: packageName,
    // Versions are strings because tools 6.4 deprecates the constants of systems this old, while the minimums have to stay
    platforms: [
        .iOS("12.0"),
        .macOS("10.14"),
        .tvOS("12.0"),
        .watchOS("5.0")
    ],
    products: [
        .library(
            name: libraryName,
            targets: [
                targetName
            ]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-docc-plugin", .upToNextMajor(from: "1.0.0")),
        .package(url: "https://github.com/dodobrands/DBThreadSafe-ios.git", .upToNextMajor(from: "3.1.0"))
    ],
    targets: [
        .target(
            name: targetName,
            dependencies: [
                .product(name: "DBThreadSafe", package: "DBThreadSafe-ios")
            ]
        ),
        .target(
            name: exampleModuleName,
            dependencies: [
                .init(stringLiteral: targetName)
            ]
        ),
        .testTarget(
            name: testsTargetName,
            dependencies: [
                .init(stringLiteral: targetName),
                .init(stringLiteral: exampleModuleName)
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
