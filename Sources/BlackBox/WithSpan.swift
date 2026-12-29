import Foundation

/// Measures an operation as a span
///
/// Logs measurement start, runs the operation exactly once and logs measurement end, however the operation finishes.
/// Result of the operation is returned and its error is rethrown unchanged.
///
/// The span is nested in the span that current code runs in. Without one it becomes the root of a new trace.
/// Logs and spans created inside the operation belong to this span.
/// - Parameters:
///   - name: Span name
///   - userInfo: Additional info you'd like to see alongside start log
///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
///   - level: level of start and end logs
///   - category: Category of start and end logs. E.g. View Lifecycle.
///   - fileID: The fileID where the span occurs. Contains module name and filename. The default is the fileID of the function where you call withSpan.
///   - function: The function where the span occurs. The default is the function name from where you call withSpan.
///   - line: The line where the span occurs. The default is the line in function from where you call withSpan.
///   - operation: Code to measure
/// - Returns: Result of the operation
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
@discardableResult
public func withSpan<R>(
    _ name: StaticString,
    userInfo: BBUserInfo? = nil,
    serviceInfo: BBServiceInfo? = nil,
    level: BBLogLevel = .debug,
    category: String? = nil,
    fileID: StaticString = #fileID,
    function: StaticString = #function,
    line: UInt = #line,
    operation: () throws -> R
) rethrows -> R {
    let span = OpenSpan(
        name,
        userInfo: userInfo,
        serviceInfo: serviceInfo,
        level: level,
        category: category,
        fileID: fileID,
        function: function,
        line: line
    )
    do {
        let result = try BlackBox.TraceContext.withValue(span.context, operation: operation)
        span.end(.success)
        return result
    } catch {
        span.end(.init(thrown: error))
        throw error
    }
}

/// Measures an asynchronous operation as a span
///
/// Logs measurement start, runs the operation exactly once and logs measurement end, however the operation finishes.
/// Result of the operation is returned and its error is rethrown unchanged.
/// The operation runs on the actor of the caller.
///
/// The span is nested in the span that current code runs in. Without one it becomes the root of a new trace.
/// Logs and spans created inside the operation belong to this span, including those created in child tasks.
/// - Parameters:
///   - name: Span name
///   - userInfo: Additional info you'd like to see alongside start log
///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
///   - level: level of start and end logs
///   - category: Category of start and end logs. E.g. View Lifecycle.
///   - fileID: The fileID where the span occurs. Contains module name and filename. The default is the fileID of the function where you call withSpan.
///   - function: The function where the span occurs. The default is the function name from where you call withSpan.
///   - line: The line where the span occurs. The default is the line in function from where you call withSpan.
///   - operation: Code to measure
/// - Returns: Result of the operation
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
@discardableResult
nonisolated(nonsending)
public func withSpan<R>(
    _ name: StaticString,
    userInfo: BBUserInfo? = nil,
    serviceInfo: BBServiceInfo? = nil,
    level: BBLogLevel = .debug,
    category: String? = nil,
    fileID: StaticString = #fileID,
    function: StaticString = #function,
    line: UInt = #line,
    operation: nonisolated(nonsending) () async throws -> R
) async rethrows -> R {
    let span = OpenSpan(
        name,
        userInfo: userInfo,
        serviceInfo: serviceInfo,
        level: level,
        category: category,
        fileID: fileID,
        function: function,
        line: line
    )
    do {
        let result = try await BlackBox.TraceContext.withValue(span.context, operation: operation)
        span.end(.success)
        return result
    } catch {
        span.end(.init(thrown: error))
        throw error
    }
}

/// Started span that is waiting for its end
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private struct OpenSpan {
    private let blackBox: BlackBox
    private let startEvent: BlackBox.StartEvent
    private let serviceInfo: BBServiceInfo?
    private let category: String?
    private let fileID: StaticString
    private let function: StaticString
    private let line: UInt

    var context: BlackBox.TraceContext? {
        startEvent.trace
    }

    init(
        _ name: StaticString,
        userInfo: BBUserInfo?,
        serviceInfo: BBServiceInfo?,
        level: BBLogLevel,
        category: String?,
        fileID: StaticString,
        function: StaticString,
        line: UInt
    ) {
        // Loggers that received the start must receive the end, even if the instance is replaced meanwhile
        self.blackBox = BlackBox.current
        self.startEvent = blackBox.logStart(
            name,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: level,
            category: category,
            parentEvent: nil,
            fileID: fileID,
            function: function,
            line: line
        )
        self.serviceInfo = serviceInfo
        self.category = category
        self.fileID = fileID
        self.function = function
        self.line = line
    }

    func end(_ outcome: BlackBox.EndEvent.Outcome) {
        blackBox.logEnd(
            startEvent,
            message: nil,
            userInfo: nil,
            // Loggers that route events by service info have to route the end the same way as the start
            serviceInfo: serviceInfo,
            category: category,
            outcome: outcome,
            fileID: fileID,
            function: function,
            line: line
        )
    }
}

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private extension BlackBox.EndEvent.Outcome {
    /// Outcome of an operation that threw an error
    init(thrown error: any Error) {
        // Cancellation often arrives as another error: URLSession throws URLError.cancelled, services wrap it into their own errors.
        // So the task is asked too. The error type still matters when the operation awaited another task that was cancelled on its own.
        if Task.isCancelled || error is CancellationError {
            self = .cancellation(error)
        } else {
            self = .failure(error)
        }
    }
}
