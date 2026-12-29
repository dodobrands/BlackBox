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

Swift puts a memory address into the default domain of such a type, and it changes on each launch. Crashlytics then can't group these errors. `errorDomain` replaces the default domain. BlackBox removes the address from the message itself.

### System errors

`NSError` and the types that wrap it, such as `URLError`, `CocoaError` and `POSIXError`, have no case to show. Their message is the domain, the code and `localizedDescription`:

```
NSCocoaErrorDomain 4: The file doesn’t exist.
```

> Important: The text depends on the language of the app and may contain file names and other user data. To find or group such errors, use the domain and the code.

Other system errors, such as `DecodingError`, are ordinary Swift types. Their message starts with the domain and may include Swift's own description of the error.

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
