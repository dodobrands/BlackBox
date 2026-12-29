# Logging Errors

Control the message, level, code and details of a logged error.

## Overview

Any `Swift.Error` can be logged:

```swift
enum ParsingError: Error {
    case unknownCategory(rawValue: Int)
}

BlackBox.log(ParsingError.unknownCategory(rawValue: 9))
```

By default the message is the type and the case, `ParsingError.unknownCategory`, and the level is [`error`](doc:BlackBox/BBLogLevel/error). If the error is declared in another module, the message starts with that module's name. The associated value `9` is not logged.

### Add details, a fixed code and a domain

Conform the error to `CustomNSError`. `errorUserInfo` becomes [`userInfo`](doc:BlackBox/BlackBox/GenericEvent/userInfo) of the event:

```swift
import Foundation

extension ParsingError: CustomNSError {
    var errorCode: Int {
        switch self {
        case .unknownCategory: return 0
        }
    }

    var errorUserInfo: [String: Any] {
        switch self {
        case .unknownCategory(let rawValue): return ["rawValue": rawValue]
        }
    }
}
```

Set `errorCode` if you send errors to analytics or Crashlytics. Without it Swift numbers the cases itself, and adding, removing or changing a case can give an old error a new code.

For a `private` error, or one declared inside a function, set `errorDomain` too, in the same `CustomNSError` conformance:

```swift
static var errorDomain: String { "ParsingError" }
```

Swift puts a memory address into the default domain and message of such a type, and it changes on each launch. Crashlytics then can't group these errors. `errorDomain` fixes both.

### Change the message

```swift
extension ParsingError: BBLogMessageProvider {
    var logMessage: String {
        switch self {
        case .unknownCategory: return "Unknown category in menu"
        }
    }
}
```

### Change the level

```swift
extension ParsingError: BBLogLevelProvider {
    var level: BBLogLevel {
        switch self {
        case .unknownCategory(let rawValue):
            // Category 2 is retired but still present in old orders
            return rawValue == 2 ? .warning : .error
        }
    }
}
```
