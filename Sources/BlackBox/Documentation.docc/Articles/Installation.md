# Installation
How to add BlackBox to your project

BlackBox requires Xcode 27 with Swift 6.4 or newer.

BlackBox supports every system Xcode 27 can build for:
- iOS 15 and newer;
- macOS 12 and newer;
- tvOS 15 and newer;
- watchOS 9 and newer.

These minimums are a limit of the toolchain. The package manifest still declares iOS 12, macOS 10.14, tvOS 12 and watchOS 5, so BlackBox itself doesn't raise the deployment target of your app.

SPM:
```swift
dependencies: [
    .package(
        url: "https://github.com/dodobrands/BlackBox.git", 
        .upToNextMajor(from: "6.2.0")
    )
]
```
