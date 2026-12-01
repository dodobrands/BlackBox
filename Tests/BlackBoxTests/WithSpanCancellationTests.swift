import XCTest
@testable import BlackBox

/// How `withSpan` tells cancellation from failure.
///
/// The operation was cancelled when it threw and either its task is cancelled or the error is `CancellationError`.
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class WithSpanCancellationTests: LoggerSpyTestCase {
    // MARK: - Task is cancelled while the operation runs

    func test_cancelledSleep_isCancellation() async {
        let result = await cancelWhileRunning {
            try await Task.sleep(nanoseconds: longSleep)
        }

        XCTAssertTrue(result.failure is CancellationError)
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .cancellation)
        XCTAssertTrue(outcome?.error is CancellationError)
    }

    func test_cancellationWrappedIntoDomainError_isCancellation() async {
        let result = await cancelWhileRunning {
            do {
                try await Task.sleep(nanoseconds: longSleep)
            } catch {
                throw DomainError(underlying: error)
            }
        }

        XCTAssertTrue(result.failure is DomainError)
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .cancellation)
        XCTAssertTrue(outcome?.error is DomainError)
    }

    func test_cancellationReportedAsURLError_isCancellation() async {
        let result = await cancelWhileRunning {
            do {
                try await Task.sleep(nanoseconds: longSleep)
            } catch {
                throw URLError(.cancelled)
            }
        }

        XCTAssertEqual((result.failure as? URLError)?.code, .cancelled)
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .cancellation)
        XCTAssertEqual((outcome?.error as? URLError)?.code, .cancelled)
    }

    func test_urlErrorWrappedIntoDomainError_isCancellation() async {
        let result = await cancelWhileRunning {
            do {
                try await Task.sleep(nanoseconds: longSleep)
            } catch {
                throw DomainError(underlying: URLError(.cancelled))
            }
        }

        XCTAssertTrue(result.failure is DomainError)
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
    }

    func test_operationThatIgnoresCancellationAndReturns_isSuccess() async {
        let result = await cancelWhileRunning {
            try? await Task.sleep(nanoseconds: longSleep)
            return Task.isCancelled
        }

        XCTAssertEqual(result.success, true, "Task must be cancelled by the time the operation returns")
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .success)
    }

    func test_cancellation_logsStartAndEndExactlyOnce() async {
        _ = await cancelWhileRunning {
            try await Task.sleep(nanoseconds: longSleep)
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
    }

    func test_cancellation_withoutLoggers_reachesCaller() async {
        BlackBox.instance = .init(loggers: [])
        let result = await cancelWhileRunning {
            try await Task.sleep(nanoseconds: longSleep)
        }
        XCTAssertTrue(result.failure is CancellationError)
    }

    // MARK: - Task is not cancelled

    func test_awaitingAnotherCancelledTask_isCancellation() async {
        do {
            try await withSpan("Test") {
                let other = Task {
                    try await Task.sleep(nanoseconds: longSleep)
                }
                other.cancel()
                try await other.value
            }
            XCTFail("Expected the error of the cancelled task")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }

        XCTAssertFalse(Task.isCancelled, "Only the awaited task is cancelled")
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .cancellation)
        XCTAssertTrue(outcome?.error is CancellationError)
    }

    func test_ordinaryError_isFailure() async {
        try? await withSpan("Test") {
            await Task.yield()
            throw Boom()
        }

        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .failure)
        XCTAssertTrue(outcome?.error is Boom)
    }

    // MARK: - Synchronous span

    func test_syncSpan_cancellationErrorInCancelledTask_isCancellation() async {
        let result = await runInCancelledTask {
            try withSpan("Test") {
                try Task.checkCancellation()
            }
        }

        XCTAssertTrue(result.failure is CancellationError)
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
    }

    func test_syncSpan_domainErrorInCancelledTask_isCancellation() async {
        let result = await runInCancelledTask {
            try withSpan("Test") {
                throw DomainError(underlying: CancellationError())
            }
        }

        XCTAssertTrue(result.failure is DomainError)
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .cancellation)
        XCTAssertTrue(outcome?.error is DomainError)
    }

    func test_syncSpan_returnInCancelledTask_isSuccess() async {
        let result = await runInCancelledTask {
            withSpan("Test") { Task.isCancelled }
        }

        XCTAssertEqual(result.success, true, "Task must be cancelled while the operation runs")
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .success)
    }

    func test_syncSpan_cancellationErrorWithoutCancelledTask_isCancellation() {
        try? withSpan("Test") {
            throw CancellationError()
        }
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
    }

    func test_syncSpan_ordinaryError_isFailure() {
        try? withSpan("Test") {
            throw Boom()
        }
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .failure)
    }
}

// MARK: - Helpers

/// Long enough to never elapse: a cancelled sleep throws at once
private let longSleep: UInt64 = 5_000_000_000

private struct DomainError: Error {
    let underlying: any Error
}

private struct Boom: Error {}

/// Runs the operation inside an asynchronous span and cancels its task as soon as the operation has started
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private func cancelWhileRunning<R: Sendable>(
    _ operation: @escaping @Sendable () async throws -> R
) async -> Result<R, any Error> {
    let (started, signal) = AsyncStream<Void>.makeStream()
    let task = Task {
        try await withSpan("Test") {
            signal.yield()
            return try await operation()
        }
    }
    for await _ in started { break }
    task.cancel()
    return await task.result
}

/// Runs the operation in a task that is already cancelled
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private func runInCancelledTask<R: Sendable>(
    _ operation: @escaping @Sendable () throws -> R
) async -> Result<R, any Error> {
    await Task {
        withUnsafeCurrentTask { $0?.cancel() }
        return try operation()
    }.result
}

private extension Result {
    var success: Success? {
        guard case .success(let value) = self else { return nil }
        return value
    }

    var failure: Failure? {
        guard case .failure(let error) = self else { return nil }
        return error
    }
}
