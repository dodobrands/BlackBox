# Tracing
Link logs and measurements of one operation together

## Overview
A span is a measured operation: it has a name, a start, an end and an outcome. Spans nest in each other, and a tree of spans is a trace.

Every log remembers the span it was written in. A logger can use it to show the whole operation: how long each step took, which logs and errors belong to it, and how it finished.

BlackBox creates trace and span identifiers itself, in [W3C Trace Context](https://www.w3.org/TR/trace-context/) format, and hands the same identifiers to every logger. Code that writes logs needs nothing but `import BlackBox`.

> Important: Spans require iOS 13, macOS 10.15, tvOS 13 or watchOS 6. For details, see <doc:Tracing#Availability>.

## Measuring an operation
Wrap an operation with `withSpan`:
```swift
func loadMenu() async throws -> Menu {
    try await withSpan("Load menu", level: .info) {
        log(info: "Loading menu")
        return try await fetchMenu()
    }
}
```

`withSpan` does the following:
- logs start of the measurement;
- runs the operation exactly once;
- logs end of the measurement, even if the operation throws an error or gets cancelled;
- returns result of the operation, or rethrows its error unchanged.

A span started inside of another span becomes its child: it stays in the same trace and remembers its parent. A span started outside of spans begins a new trace.

Logs written inside of the operation belong to the span. This is true for ``log(info:userInfo:serviceInfo:category:fileID:function:line:)``, for ``log(error:serviceInfo:category:fileID:function:line:)`` and for every method of ``BlackBox/BlackBox`` you already use.

### Synchronous code
`withSpan` doesn't force your code to be asynchronous. There is a synchronous version, and a `Task` created inside of it inherits the span:
```swift
func didTap() {
    withSpan("Pay tap") {
        log(info: "Pay tapped")
        checkoutTask = Task {
            // Runs after "Pay tap" has ended and still belongs to it
            do {
                try await withSpan("Checkout") {
                    try await checkout()
                }
            } catch {
                // A cancelled operation is not an error
                if !(Task.isCancelled || error is CancellationError) {
                    log(error: error)
                }
            }
        }
    }
}
```
"Checkout" is a child of "Pay tap", although it starts when "Pay tap" has already ended.

### Where the span follows your code
The span is stored in a task local value, so it follows the code the same way:

| Code inside of the operation | Span |
| --- | --- |
| Synchronous calls | Kept |
| Code after `await`, calls to actors, `MainActor.run` | Kept |
| `Task { }`, `async let`, child tasks of a task group | Inherited |
| `Task.detached`, GCD blocks, delegates, completion handlers | Lost |

### Completion handlers
`withSpan` can't measure an operation that finishes in a completion handler: the span ends when the closure of `withSpan` returns, and the handler is called later. Start the measurement with `BlackBox.debugStart` instead, then restore its span in the handler and end the measurement there:
```swift
func loadAddress(completion: @escaping () -> Void) {
    let start = BlackBox.debugStart("Load address")
    geocoder.address { address in
        BlackBox.TraceContext.withValue(start.trace) {
            BlackBox.info("Address loaded", userInfo: ["address": address])
        }
        BlackBox.logEnd(start)
        completion()
    }
}
```

> Note: BlackBox events are not `Sendable`, so a `@Sendable` handler can't capture `start` in Swift 6 language mode. In that case wrap the call into `withCheckedContinuation` and measure it with asynchronous `withSpan`. The outcome of the operation is then reported in ``BlackBox/BlackBox/EndEvent/outcome``.

In a GCD block, a delegate method or `Task.detached` the span is restored the same way: capture ``BlackBox/BlackBox/TraceContext/current`` before leaving and pass it to `BlackBox.TraceContext.withValue`.

### Starting a new trace
Pass `nil` to make spans start a new trace, even if they are created inside of another span:
```swift
BlackBox.TraceContext.withValue(nil) {
    withSpan("Handle push") {
        log(info: "Push received")
    }
}
```

## Errors and cancellation
`withSpan` doesn't log errors of the operation. It reports how the operation finished in ``BlackBox/BlackBox/EndEvent/outcome`` of the end event:

| Operation | Outcome |
| --- | --- |
| Returned a value, even if its task was cancelled meanwhile | `success` |
| Threw an error while its task was cancelled, or threw `CancellationError` | `cancellation` |
| Threw any other error | `failure` |

The task is checked along with the error type, because cancellation often arrives as another error: `URLSession` throws `URLError.cancelled`, and your services may wrap it into errors of their own.

If you log errors of the operation yourself, skip the cancelled ones with the same rule. Otherwise each cancelled operation counts as an error:
```swift
func pay() async {
    do {
        try await withSpan("Checkout") {
            try await checkout()
        }
    } catch {
        // A cancelled operation is not an error
        if !(Task.isCancelled || error is CancellationError) {
            log(error: error)
        }
    }
}
```

## Passing the trace to a server
BlackBox doesn't send anything over the network. Your network layer can read ``BlackBox/BlackBox/TraceContext/current`` and build a `traceparent` header out of it:
```swift
func addTraceparent(to request: inout URLRequest) {
    guard let trace = BlackBox.TraceContext.current else { return }
    request.setValue("00-\(trace.traceID)-\(trace.spanID)-01", forHTTPHeaderField: "traceparent")
}
```
Description of ``BlackBox/BlackBox/TraceID`` is 32 lowercase hex digits and description of ``BlackBox/BlackBox/SpanID`` is 16, just as the header needs. The last part of the header is trace flags: `01` marks the request as sampled. BlackBox itself doesn't sample anything, so choose the flags together with your backend.

## Name conflict with log
`log(info:)` and `log(error:)` are global functions. Anything else named `log` hides them: a local constant, a property or a method of the type you are in.
```swift
let log = BlackBox.debugStart("Track order")
log(info: "Tracking order") // error: cannot call value of non-function type
```
The conflict is always a compilation error, a call never goes to a wrong place silently. There are three ways out:
- rename what hides the function, e.g. `let measurement = BlackBox.debugStart("Track order")`;
- name the module with a module selector, available since Swift 6.3: `BlackBox::log(info: "Tracking order")`;
- call `BlackBox.info("Tracking order")`: it is linked to the span the same way.

> Note: `BlackBox.log(info:)` doesn't compile. `BlackBox` followed by a dot is the class, not the module.

## Existing code
Nothing has to be rewritten. `BlackBox.log`, `BlackBox.debug`, `BlackBox.info` and errors are linked to the span they are called in.

`BlackBox.logStart` and its variants also start a span, with a few differences from `withSpan`:

| | `withSpan` | `logStart` and `logEnd` |
| --- | --- | --- |
| Gets trace and span identifiers | Yes | Yes |
| Becomes a child of the span it is started in | Yes | Yes |
| Logs inside belong to it | Yes | No, they stay in the outer span |
| Ends when the operation throws or gets cancelled | Yes | Only if you call `logEnd` on every path |
| Reports outcome | Yes | No, outcome is `nil` |

## Reading the trace in loggers
``BBLoggerProtocol`` is the same as before. A span arrives as a usual pair of `logStart` and `logEnd`, so loggers that know nothing about traces keep working.

A logger that needs the trace reads it from ``BlackBox/BlackBox/GenericEvent/trace``:

| Event | Trace |
| --- | --- |
| Log or error | Span it was created in. `nil` outside of spans |
| ``BlackBox/BlackBox/StartEvent`` | New span that the measurement starts |
| ``BlackBox/BlackBox/EndEvent`` | Span of its start event |

```swift
final class TraceLogger: BBLoggerProtocol {
    private let output: (String) -> Void

    init(output: @escaping (String) -> Void) {
        self.output = output
    }

    func log(_ event: BlackBox.GenericEvent) {
        output(line(for: event))
    }

    func log(_ event: BlackBox.ErrorEvent) {
        output(line(for: event))
    }

    func logStart(_ event: BlackBox.StartEvent) {
        output(line(for: event))
    }

    func logEnd(_ event: BlackBox.EndEvent) {
        output(line(for: event) + " " + status(of: event))
    }

    private func line(for event: BlackBox.GenericEvent) -> String {
        guard let trace = event.trace else { return event.message }

        var line = "\(event.message) trace=\(trace.traceID) span=\(trace.spanID)"
        if let parentSpanID = trace.parentSpanID {
            line += " parent=\(parentSpanID)"
        }
        return line
    }

    private func status(of event: BlackBox.EndEvent) -> String {
        switch event.outcome {
        case .success:
            return "succeeded"
        case .failure:
            return "failed"
        case .cancellation:
            return "cancelled"
        case nil:
            // Measurement was ended with logEnd, which doesn't know how the operation finished
            return "ended"
        }
    }
}
```

> Important: Read the trace from the event, not from ``BlackBox/BlackBox/TraceContext/current``. The event captures it at the moment of creation, and a logger may process the event later on a queue of its own.

## Testing
``withLoggers(_:operation:)-5ubbt`` replaces loggers for the duration of an operation. Each test gets its own loggers and doesn't touch ``BlackBox/BlackBox/instance``, so tests can run in parallel:
```swift
func test_loadMenu_logsInsideOfSpan() async throws {
    let logger = LoggerSpy()

    try await withLoggers([logger]) {
        _ = try await service.loadMenu()
    }

    let span = try XCTUnwrap(logger.startEvents.first?.trace)
    XCTAssertEqual(logger.genericEvents.first?.trace, span)
}
```
`LoggerSpy` here is your own ``BBLoggerProtocol`` that remembers received events.

## Availability
Spans rely on Swift Concurrency, which starts later than the systems BlackBox supports.

| API | Available on |
| --- | --- |
| `withSpan`, `withLoggers`, `BlackBox.TraceContext.withValue` | iOS 13, macOS 10.15, tvOS 13, watchOS 6 |
| `log(info:)`, `log(error:)`, `BlackBox.TraceContext.current`, `trace` of events | Every supported system |

On older systems ``BlackBox/BlackBox/TraceContext/current`` is always `nil` and logs just have no trace.

If your code supports older systems, check availability before starting a span:
```swift
if #available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *) {
    withSpan("Parse menu") {
        parseMenu()
    }
} else {
    parseMenu()
}
```

## Topics

### Spans
- ``withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8``
- ``withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-1i4tc``

### Logs
- ``log(info:userInfo:serviceInfo:category:fileID:function:line:)``
- ``log(error:serviceInfo:category:fileID:function:line:)``

### Trace context
- ``BlackBox/BlackBox/TraceContext``
- ``BlackBox/BlackBox/TraceID``
- ``BlackBox/BlackBox/SpanID``
- ``BlackBox/BlackBox/EndEvent/Outcome``

### Testing
- ``withLoggers(_:operation:)-5ubbt``
- ``withLoggers(_:operation:)-6ozh6``
