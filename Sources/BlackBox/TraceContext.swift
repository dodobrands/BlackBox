import Foundation

extension BlackBox {
    /// Position of an event in a trace: the trace it belongs to and the span that was active when the event was created.
    ///
    /// Identifiers follow W3C Trace Context, so all loggers and your network layer can share them.
    public struct TraceContext: Sendable, Hashable {
        /// Trace the span belongs to
        public let traceID: TraceID
        /// The span itself
        public let spanID: SpanID
        /// Span this one is nested in. `nil` for the root span of a trace.
        public let parentSpanID: SpanID?
    }

    /// Identifier of a trace: 16 random bytes, never all zeroes
    public struct TraceID: Sendable, Hashable, CustomStringConvertible {
        let high: UInt64
        let low: UInt64

        /// 32 lowercase hex digits
        public var description: String {
            high.fixedWidthHex + low.fixedWidthHex
        }
    }

    /// Identifier of a span: 8 random bytes, never all zeroes
    public struct SpanID: Sendable, Hashable, CustomStringConvertible {
        let rawValue: UInt64

        /// 16 lowercase hex digits
        public var description: String {
            rawValue.fixedWidthHex
        }
    }
}

// MARK: - Current context
extension BlackBox.TraceContext {
    /// Context of the span that current code runs in. `nil` outside of spans.
    ///
    /// Always `nil` on systems older than iOS 13, macOS 10.15, tvOS 13 and watchOS 6.
    public static var current: BlackBox.TraceContext? {
        if #available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *) {
            return TraceContextStorage.current
        }
        return nil
    }

    /// Runs operation with provided context as ``current``
    ///
    /// Context doesn't follow the code into GCD blocks, delegates, completion handlers and `Task.detached`.
    /// Capture ``current`` before leaving and restore it with this method.
    /// Pass `nil` to make spans inside the operation start a new trace.
    /// - Parameters:
    ///   - context: Context to make current
    ///   - operation: Code to run with the context
    /// - Returns: Result of the operation
    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    @discardableResult
    public static func withValue<R>(
        _ context: BlackBox.TraceContext?,
        operation: () throws -> R
    ) rethrows -> R {
        try TraceContextStorage.$current.withValue(context, operation: operation)
    }

    /// Runs asynchronous operation with provided context as ``current``
    ///
    /// Context doesn't follow the code into GCD blocks, delegates, completion handlers and `Task.detached`.
    /// Capture ``current`` before leaving and restore it with this method.
    /// Pass `nil` to make spans inside the operation start a new trace.
    /// - Parameters:
    ///   - context: Context to make current
    ///   - operation: Code to run with the context
    /// - Returns: Result of the operation
    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    @discardableResult
    nonisolated(nonsending)
    public static func withValue<R>(
        _ context: BlackBox.TraceContext?,
        operation: nonisolated(nonsending) () async throws -> R
    ) async rethrows -> R {
        try await TraceContextStorage.$current.withValue(context, operation: operation)
    }
}

// The task local needs Swift Concurrency, which starts later than the package's minimum systems
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private enum TraceContextStorage {
    @TaskLocal static var current: BlackBox.TraceContext?
}

// MARK: - New contexts
extension BlackBox.TraceContext {
    /// Context of a new span: nested in the parent, or the root of a new trace
    static func child(of parent: BlackBox.TraceContext?) -> BlackBox.TraceContext {
        BlackBox.TraceContext(
            traceID: parent?.traceID ?? .random(),
            spanID: .random(),
            parentSpanID: parent?.spanID
        )
    }
}

extension BlackBox.TraceID {
    static func random() -> BlackBox.TraceID {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }

    static func random<Generator: RandomNumberGenerator>(using generator: inout Generator) -> BlackBox.TraceID {
        // W3C Trace Context treats an all-zero ID as invalid
        while true {
            let traceID = BlackBox.TraceID(high: generator.next(), low: generator.next())
            if traceID.high != 0 || traceID.low != 0 { return traceID }
        }
    }
}

extension BlackBox.SpanID {
    static func random() -> BlackBox.SpanID {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }

    static func random<Generator: RandomNumberGenerator>(using generator: inout Generator) -> BlackBox.SpanID {
        // W3C Trace Context treats an all-zero ID as invalid
        while true {
            let spanID = BlackBox.SpanID(rawValue: generator.next())
            if spanID.rawValue != 0 { return spanID }
        }
    }
}

private extension UInt64 {
    /// Leading zeroes are kept: W3C IDs have a fixed width
    var fixedWidthHex: String {
        let digits = String(self, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
    }
}
