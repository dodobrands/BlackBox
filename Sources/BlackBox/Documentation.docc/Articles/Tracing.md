# Tracing
Link logs and measurements of one operation together

## Overview
A span is a measured operation: it has a name, a start, an end and an outcome. Spans nest in each other, and a tree of spans is a trace.

Every log remembers the span it was written in. A logger can use it to show the whole operation: how long each step took, which logs and errors belong to it, and how it finished.

BlackBox creates trace and span identifiers itself, in [W3C Trace Context](https://www.w3.org/TR/trace-context/) format, and hands the same identifiers to every logger. Code that writes logs needs nothing but `import BlackBox`.

## Measuring an operation
Wrap an operation with [`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8):
```swift
func loadMenu() async throws -> Menu {
    try await withSpan("Load menu", level: .info) {
        BlackBox.info("Loading menu")
        return try await fetchMenu()
    }
}
```

[`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8) does the following:
- logs start of the measurement;
- runs the operation exactly once;
- logs end of the measurement, even if the operation throws an error or gets cancelled;
- returns result of the operation, or rethrows its error unchanged.

A span started inside of another span becomes its child: it stays in the same trace and remembers its parent. A span started outside of spans begins a new trace.

Logs written inside of the operation belong to the span. Write them with the methods of ``BlackBox/BlackBox`` you already use.

The end of a span goes to the loggers that received its start, even if you replace ``BlackBox/BlackBox/instance`` in between.

### Synchronous code
[`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8) doesn't force your code to be asynchronous. There is a synchronous version, and a `Task` created inside of it inherits the span:
```swift
func didTap() {
    withSpan("Pay tap") {
        BlackBox.info("Pay tapped")
        checkoutTask = Task {
            // Runs after "Pay tap" has ended and still belongs to it
            do {
                try await withSpan("Checkout") {
                    try await checkout()
                }
            } catch {
                // A cancelled operation is not an error
                if !(Task.isCancelled || error is CancellationError) {
                    BlackBox.log(error)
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
[`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8) can't measure an operation that finishes in a completion handler: the span ends when the closure of `withSpan` returns, and the handler is called later. Start the measurement with [`BlackBox.debugStart`](doc:BlackBox/BlackBox/debugStart(_:userInfo:serviceInfo:category:parentEvent:fileID:function:line:)) instead, then restore its span in the handler and end the measurement there:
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

> Note: BlackBox events are not `Sendable`, so a `@Sendable` handler can't capture `start` in Swift 6 language mode. In that case wrap the call into `withCheckedContinuation` and measure it with asynchronous [`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-1i4tc). The outcome of the operation is then reported in ``BlackBox/BlackBox/EndEvent/outcome``.

In a GCD block, a delegate method or `Task.detached` the span is restored the same way: capture ``BlackBox/BlackBox/TraceContext/current`` before leaving and pass it to [`BlackBox.TraceContext.withValue`](doc:BlackBox/BlackBox/TraceContext/withValue(_:operation:)-51ldh).

### Starting a new trace
Pass `nil` to make spans start a new trace, even if they are created inside of another span:
```swift
BlackBox.TraceContext.withValue(nil) {
    withSpan("Handle push") {
        BlackBox.info("Push received")
    }
}
```

## Errors and cancellation
[`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8) doesn't log errors of the operation. It reports how the operation finished in ``BlackBox/BlackBox/EndEvent/outcome`` of the end event:

| Operation | Outcome |
| --- | --- |
| Returned a value, even if its task was cancelled meanwhile | [`success`](doc:BlackBox/BlackBox/EndEvent/Outcome/success) |
| Threw an error while its task was cancelled, or threw `CancellationError` | [`cancellation`](doc:BlackBox/BlackBox/EndEvent/Outcome/cancellation(_:)) |
| Threw any other error | [`failure`](doc:BlackBox/BlackBox/EndEvent/Outcome/failure(_:)) |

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
            BlackBox.log(error)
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

## Existing code
Nothing has to be rewritten. [`BlackBox.log`](doc:BlackBox/BlackBox/log(_:userInfo:serviceInfo:level:category:parentEvent:fileID:function:line:)), [`BlackBox.debug`](doc:BlackBox/BlackBox/debug(_:userInfo:serviceInfo:category:parentEvent:fileID:function:line:)), [`BlackBox.info`](doc:BlackBox/BlackBox/info(_:userInfo:serviceInfo:category:parentEvent:fileID:function:line:)) and errors are linked to the span they are called in.

[`BlackBox.logStart`](doc:BlackBox/BlackBox/logStart(_:userInfo:serviceInfo:level:category:parentEvent:fileID:function:line:)) and its variants also start a span, with a few differences from [`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8):

| | [`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8) | [`logStart`](doc:BlackBox/BlackBox/logStart(_:userInfo:serviceInfo:level:category:parentEvent:fileID:function:line:)) and [`logEnd`](doc:BlackBox/BlackBox/logEnd(_:message:userInfo:serviceInfo:category:fileID:function:line:)) |
| --- | --- | --- |
| Gets trace and span identifiers | Yes | Yes |
| Becomes a child of the span it is started in | Yes | Yes |
| Logs inside belong to it | Yes | No, they stay in the outer span |
| Ends when the operation throws or gets cancelled | Yes | Only if you call `logEnd` on every path |
| Reports outcome | Yes | No, outcome is `nil` |

## Reading the trace in loggers
``BBLoggerProtocol`` is the same as before. A span arrives as a usual pair of [`logStart`](doc:BlackBox/BBLoggerProtocol/logStart(_:)) and [`logEnd`](doc:BlackBox/BBLoggerProtocol/logEnd(_:)), so loggers that know nothing about traces keep working.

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
[`withSpan`](doc:withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8), [`withLoggers`](doc:withLoggers(_:operation:)-5ubbt) and [`BlackBox.TraceContext.withValue`](doc:BlackBox/BlackBox/TraceContext/withValue(_:operation:)-51ldh) are marked `@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)`, because the package manifest declares older systems. You don't have to check availability in your code: see <doc:Installation>.

## Topics

### Spans
- ``withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-87hy8``
- ``withSpan(_:userInfo:serviceInfo:level:category:fileID:function:line:operation:)-1i4tc``

### Trace context
- ``BlackBox/BlackBox/TraceContext``
- ``BlackBox/BlackBox/TraceID``
- ``BlackBox/BlackBox/SpanID``
- ``BlackBox/BlackBox/EndEvent/Outcome``

### Testing
- ``withLoggers(_:operation:)-5ubbt``
- ``withLoggers(_:operation:)-6ozh6``
