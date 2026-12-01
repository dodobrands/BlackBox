# BlackBox
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdodobrands%2FBlackBox%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/dodobrands/BlackBox)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdodobrands%2FBlackBox%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/dodobrands/BlackBox)

Library for logs and measurements.

[Documentation](https://dodobrands.github.io/BlackBox/documentation/blackbox).

[Interactive Tutorials](https://dodobrands.github.io/BlackBox/tutorials/tutorial-table-of-contents).

## Tracing

Measure an operation as a span. Logs written inside of it are linked to the span, and loggers receive W3C trace and span identifiers with every event:

```swift
import BlackBox

func loadMenu() async throws -> Menu {
    try await withSpan("Load menu") {
        BlackBox.info("Loading menu")
        return try await fetchMenu()
    }
}
```

See [Tracing](https://dodobrands.github.io/BlackBox/documentation/blackbox/tracing) for synchronous code, completion handlers, cancellation and the `traceparent` header.
