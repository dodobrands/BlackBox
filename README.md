# BlackBox

[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdodobrands%2FBlackBox%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/dodobrands/BlackBox)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdodobrands%2FBlackBox%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/dodobrands/BlackBox)

A logging library for Apple platforms. You write a log, an error or a time measurement once, and BlackBox passes it to every destination you connect: the Xcode console, Instruments, a file, Firebase or your own.

```swift
import BlackBox

BlackBox.info("Menu opened", userInfo: ["city": "Dubai"], category: "Menu")
```

No setup is needed. The Xcode console shows:

```
Menu opened

[Source]
MenuScreen:12
onAppear()

[User Info]
{
  "city" : "Dubai"
}
```

A message is a string literal: `BlackBox.info("User \(id)")` does not compile. Put changing values in `userInfo`.

## Is it for you

- **You only need logs in the console.** Use Apple's `os.Logger`. It has string interpolation and privacy controls, and BlackBox has neither.
- **You want the same event in several places,** such as the console and Crashlytics. This is what BlackBox does: your code calls one API, and destinations are chosen in one place.
- **You write a library for others.** Consider [swift-log](https://github.com/apple/swift-log), a logging API made for libraries and apps to share.

## Install

You need Xcode 27. Apps can target iOS 15, macOS 12, tvOS 15, watchOS 9 or newer. BlackBox also builds for visionOS, but is not tested there.

In Xcode, choose File > Add Package Dependencies and enter `https://github.com/dodobrands/BlackBox`.

In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/dodobrands/BlackBox", from: "6.2.0")
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [.product(name: "BlackBox", package: "BlackBox")]
    )
]
```

## Log errors

```swift
enum MenuError: Error {
    case emptyCategory
}

BlackBox.log(MenuError.emptyCategory)
```

The message is `MenuError.emptyCategory`. For a nested type it includes the outer type, and for a type from another module, the module name. Associated values are not logged unless you provide them: see [Logging Errors](https://dodobrands.github.io/BlackBox/documentation/blackbox/loggingerrors).

If the error is `private` or declared inside a function, its domain contains a memory address that changes on each launch, so Crashlytics can't group such errors. Declare the error at file level without `private`, or set `errorDomain` as shown in [Logging Errors](https://dodobrands.github.io/BlackBox/documentation/blackbox/loggingerrors).

For `NSError` and the types that wrap it, such as `URLError` and `CocoaError`, the message is the domain, the code and the text: `NSCocoaErrorDomain 4: The file doesn’t exist.` The text depends on the language of the app and may contain file names and other user data.

## Measure time

```swift
let menu = try await withSpan("Load menu") {
    BlackBox.debug("Requesting menu")
    return try await fetchMenu()
}
```

BlackBox logs the start and the end with the duration, even if the operation throws. Such a measurement is called a span. Logs written inside it carry its identifier: see [Tracing](https://dodobrands.github.io/BlackBox/documentation/blackbox/tracing).

## Choose destinations

A destination is called a logger. `OSLogger` and `OSSignpostLogger` are on by default. To add another, replace the shared instance once, at app launch:

```swift
BlackBox.instance = BlackBox(
    loggers: BlackBox.defaultLoggers + [YourLogger()]
)
```

| Logger | Where logs go | Package |
| --- | --- | --- |
| `OSLogger` | Xcode console, Console.app | BlackBox |
| `OSSignpostLogger` | Instruments | BlackBox |
| `FSLogger` | Text file | BlackBox |
| `CrashlyticsLogger` | Firebase Crashlytics | [BlackBoxFirebaseCrashlytics](https://github.com/dodobrands/BlackBoxFirebaseCrashlytics) |
| `FirebasePerformanceLogger` | Firebase Performance | [BlackBoxFirebasePerformance](https://github.com/dodobrands/BlackBoxFirebasePerformance) |

To choose levels or leave out a default logger, list the loggers yourself:

```swift
BlackBox.instance = BlackBox(
    loggers: [
        OSLogger(levels: [.warning, .error])
    ]
)
```

To write to a file, add `FSLogger`. Its initializer throws, so create it in `do`/`catch`. The file grows without a limit.

The Firebase loggers are separate packages, so you download Firebase only if you use it. To write your own logger, follow the [tutorial](https://dodobrands.github.io/BlackBox/tutorials/tutorial-table-of-contents).

## Before you ship

- **Nothing is redacted.** `OSLogger` writes messages and `userInfo` to the system log as public text. Do not log personal data.
- **Loggers run on the calling thread.** A slow logger slows down the code that logs.

[Full documentation](https://dodobrands.github.io/BlackBox/documentation/blackbox)
