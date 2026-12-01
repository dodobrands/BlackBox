import XCTest
@testable import BlackBox

/// One measured operation with one log inside, both labelled for a logger that routes events by service info
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class TracingAcceptanceTests: LoggerSpyTestCase {
    func test_loggerReceivesOneSpanAndOneLogOfSameTrace() async throws {
        try await requestCheck {
            await Task.yield()
        }

        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .log, .logEnd])
        let startEvent = try XCTUnwrap(spy.startEvents.first)
        let logEvent = try XCTUnwrap(spy.genericEvents.first)
        let endEvent = try XCTUnwrap(spy.endEvents.first)

        let span = try XCTUnwrap(startEvent.trace)
        XCTAssertNil(span.parentSpanID)
        XCTAssertEqual(logEvent.trace, span)
        XCTAssertEqual(endEvent.trace, span)
        XCTAssertEqual(endEvent.outcome?.kind, .success)
    }

    func test_routingLabelsAndLevelsReachLogger() async throws {
        try await requestCheck {
            await Task.yield()
        }

        let startEvent = try XCTUnwrap(spy.startEvents.first)
        let logEvent = try XCTUnwrap(spy.genericEvents.first)
        let endEvent = try XCTUnwrap(spy.endEvents.first)

        XCTAssertEqual(startEvent.serviceInfo as? ExportRoute, .tracingOnly)
        XCTAssertEqual(endEvent.serviceInfo as? ExportRoute, .tracingOnly)
        XCTAssertEqual(logEvent.serviceInfo as? ExportRoute, .everywhere)
        XCTAssertEqual([startEvent.level, logEvent.level, endEvent.level], [.info, .info, .info])
    }

    func test_cancelledOperation_endsSpanAsCancellationWithoutErrorLog() async throws {
        let (started, signal) = AsyncStream<Void>.makeStream()
        let task = Task {
            try await requestCheck {
                signal.yield()
                try await Task.sleep(nanoseconds: 5_000_000_000)
            }
        }
        for await _ in started { break }
        task.cancel()
        let result = await task.result

        XCTAssertThrowsError(try result.get()) { error in
            XCTAssertTrue(error is CancellationError)
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .log, .logEnd])
        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertEqual(endEvent.outcome?.kind, .cancellation)
        XCTAssertEqual(endEvent.trace, spy.startEvents.first?.trace)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
}

private enum ExportRoute: Equatable {
    case tracingOnly
    case everywhere
}

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
private func requestCheck(_ check: @Sendable () async throws -> Void) async throws {
    try await withSpan("Check version", serviceInfo: ExportRoute.tracingOnly, level: .info) {
        BlackBox.info("Checking version", serviceInfo: ExportRoute.everywhere)
        try await check()
    }
}
