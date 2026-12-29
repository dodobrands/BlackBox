# ``BlackBox``

Write logs, errors and time measurements once and pass them to every destination you connect.

## Overview

Your code calls static methods of ``BlackBox/BlackBox`` or wraps an operation in [`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8). Each call creates an event, and every connected logger receives it. A logger is a destination: the console, Instruments, a file, Firebase or your own.

```swift
BlackBox.info("Menu opened", userInfo: ["city": "Dubai"], category: "Menu")
```

``OSLogger`` and ``OSSignpostLogger`` are connected by default, so this line works without setup.

BlackBox works on iOS, macOS, tvOS and watchOS. It also builds for visionOS, but is not tested there. Declarations on this site name only iOS, iPadOS and Mac Catalyst, because the site is built for iOS. To add the package, see the [README](https://github.com/dodobrands/BlackBox#install).

### Levels

| Level | How to log |
| --- | --- |
| [`debug`](doc:BlackBox/BBLogLevel/debug) | `BlackBox.debug("Cache is empty")` |
| [`info`](doc:BlackBox/BBLogLevel/info) | `BlackBox.info("Menu opened")` |
| [`warning`](doc:BlackBox/BBLogLevel/warning) | `BlackBox.log("Menu is outdated", level: .warning)` |
| [`error`](doc:BlackBox/BBLogLevel/error) | `BlackBox.log(error)` |

### Messages and values

A message is a `StaticString`, so string interpolation does not compile. Put changing values in [`userInfo`](doc:BlackBox/BlackBox/GenericEvent/userInfo):

```swift
BlackBox.debug("Logged in", userInfo: ["attempt": attempt])
```

> Important: Do not log personal data. Loggers don't redact anything.

### Firebase

Two loggers live in packages of their own: [BlackBoxFirebaseCrashlytics](https://github.com/dodobrands/BlackBoxFirebaseCrashlytics) and [BlackBoxFirebasePerformance](https://github.com/dodobrands/BlackBoxFirebasePerformance).

## Topics

### Essentials
- ``BlackBox/BlackBox``
- ``BBLogLevel``

### Errors
- <doc:LoggingErrors>
- ``BBLogMessageProvider``
- ``BBLogLevelProvider``

### Measurements
- <doc:Tracing>

### Loggers
- ``OSLogger``
- ``OSSignpostLogger``
- ``FSLogger``
- ``BBLogFormat``

### Your own logger
- <doc:CustomLoggers_1_Base>
- ``BBLoggerProtocol``

### Requirements
- <doc:Installation>
