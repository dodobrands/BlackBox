import Foundation
import DBThreadSafe

/// Replaces loggers for the duration of an operation
///
/// Everything logged inside the operation goes to provided loggers and doesn't reach loggers of ``BlackBox/BlackBox/instance``.
/// Tests that run in parallel can check their own logs this way, without replacing the shared instance.
///
/// Tasks created inside the operation keep provided loggers. `Task.detached` and GCD blocks go back to ``BlackBox/BlackBox/instance``.
/// - Parameters:
///   - loggers: Instances to receive logs of the operation
///   - operation: Code that logs
/// - Returns: Result of the operation
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
@discardableResult
public func withLoggers<R>(
    _ loggers: [BBLoggerProtocol],
    operation: () throws -> R
) rethrows -> R {
    try ScopedBlackBox.$container.withValue(
        DBThreadSafeContainer(BlackBox(loggers: loggers)),
        operation: operation
    )
}

/// Replaces loggers for the duration of an asynchronous operation
///
/// Everything logged inside the operation goes to provided loggers and doesn't reach loggers of ``BlackBox/BlackBox/instance``.
/// Tests that run in parallel can check their own logs this way, without replacing the shared instance.
///
/// Tasks created inside the operation keep provided loggers. `Task.detached` and GCD blocks go back to ``BlackBox/BlackBox/instance``.
/// - Parameters:
///   - loggers: Instances to receive logs of the operation
///   - operation: Code that logs
/// - Returns: Result of the operation
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
@discardableResult
nonisolated(nonsending)
public func withLoggers<R>(
    _ loggers: [BBLoggerProtocol],
    operation: nonisolated(nonsending) () async throws -> R
) async rethrows -> R {
    try await ScopedBlackBox.$container.withValue(
        DBThreadSafeContainer(BlackBox(loggers: loggers)),
        operation: operation
    )
}

extension BlackBox {
    /// Instance that static methods and global functions log to: the one scoped by `withLoggers`, or ``instance``
    static var current: BlackBox {
        if #available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *), let container = ScopedBlackBox.container {
            return container.read()
        }
        return instance
    }
}

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private enum ScopedBlackBox {
    // A task local has to be Sendable and loggers are not, so the instance travels inside a locked container
    @TaskLocal static var container: DBThreadSafeContainer<BlackBox>?
}
