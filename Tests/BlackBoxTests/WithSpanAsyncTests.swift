import XCTest
@testable import BlackBox

/// Every operation here suspends at least once, so the asynchronous `withSpan` is the one under test.
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class WithSpanAsyncTests: LoggerSpyTestCase {
    // MARK: - Operation

    func test_returnsOperationResult() async {
        let result = await withSpan("Test") {
            await Task.yield()
            return "General Kenobi"
        }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_runsOperationExactlyOnce() async {
        var runs = 0
        await withSpan("Test") {
            await Task.yield()
            runs += 1
        }
        XCTAssertEqual(runs, 1)
    }

    func test_rethrowsOperationErrorUnchanged() async {
        do {
            try await withSpan("Test") {
                await Task.yield()
                throw AnakinKills.younglings(count: 11)
            }
            XCTFail("Expected the operation error")
        } catch {
            XCTAssertEqual(error as? AnakinKills, .younglings(count: 11))
        }
    }

    func test_runsThrowingOperationExactlyOnce() async {
        var runs = 0
        try? await withSpan("Test") {
            await Task.yield()
            runs += 1
            throw AnakinKills.maceWindu
        }
        XCTAssertEqual(runs, 1)
    }

    // MARK: - Delivery

    func test_logsStartBeforeOperationAndEndAfterIt() async {
        await withSpan("Test") {
            await Task.yield()
            BlackBox.log("Inside")
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .log, .logEnd])
    }

    func test_logsStartAndEndExactlyOnce_whenOperationThrows() async {
        try? await withSpan("Test") {
            await Task.yield()
            throw AnakinKills.maceWindu
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
    }

    func test_eachLoggerReceivesExactlyOneStartAndOneEnd() async {
        let secondSpy = LoggerSpy()
        BlackBox.instance = .init(loggers: [spy, secondSpy])

        await withSpan("Test") {
            await Task.yield()
        }

        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertEqual(secondSpy.calls.map(\.method), [.logStart, .logEnd])
    }

    func test_endGoesToLoggersThatReceivedStart_whenInstanceIsReplacedDuringOperation() async {
        let replacementSpy = LoggerSpy()

        await withSpan("Test") {
            await Task.yield()
            BlackBox.instance = .init(loggers: [replacementSpy])
        }

        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertTrue(replacementSpy.calls.isEmpty)
    }

    func test_endEventRefersToStartEvent() async throws {
        await withSpan("Test") {
            await Task.yield()
        }
        let startEvent = try XCTUnwrap(spy.startEvents.first)
        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertTrue(endEvent.startEvent === startEvent)
    }

    func test_withoutLoggers_returnsOperationResult() async {
        BlackBox.instance = .init(loggers: [])
        let result = await withSpan("Test") {
            await Task.yield()
            return "General Kenobi"
        }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_withoutLoggers_rethrowsOperationError() async {
        BlackBox.instance = .init(loggers: [])
        do {
            try await withSpan("Test") {
                await Task.yield()
                throw AnakinKills.maceWindu
            }
            XCTFail("Expected the operation error")
        } catch {
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    // MARK: - Events

    func test_startEvent_carriesArguments() async throws {
        let line: UInt = #line + 1
        await withSpan(
            "Test",
            userInfo: ["name": "Kenobi"],
            serviceInfo: Lightsaber(color: "purple"),
            level: .warning,
            category: "Analytics"
        ) {
            await Task.yield()
        }

        let startEvent = try XCTUnwrap(spy.startEvents.first)
        XCTAssertEqual(startEvent.message, "Start: Test")
        XCTAssertEqual(startEvent.userInfo as? [String: String], ["name": "Kenobi"])
        XCTAssertEqual(startEvent.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
        XCTAssertEqual(startEvent.level, .warning)
        XCTAssertEqual(startEvent.category, "Analytics")
        XCTAssertEqual(startEvent.source.fileID.description, "BlackBoxTests/WithSpanAsyncTests.swift")
        XCTAssertEqual(startEvent.source.function.description, "test_startEvent_carriesArguments()")
        XCTAssertEqual(startEvent.source.line, line)
    }

    func test_startEvent_defaultLevel() async {
        await withSpan("Test") {
            await Task.yield()
        }
        XCTAssertEqual(spy.startEvents.first?.level, .debug)
    }

    func test_endEvent_carriesServiceInfoLevelCategoryAndSource() async throws {
        let line: UInt = #line + 1
        await withSpan(
            "Test",
            userInfo: ["name": "Kenobi"],
            serviceInfo: Lightsaber(color: "purple"),
            level: .warning,
            category: "Analytics"
        ) {
            await Task.yield()
        }

        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertEqual(endEvent.message, "End: Test")
        XCTAssertNil(endEvent.userInfo)
        XCTAssertEqual(endEvent.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
        XCTAssertEqual(endEvent.level, .warning)
        XCTAssertEqual(endEvent.category, "Analytics")
        XCTAssertEqual(endEvent.source.fileID.description, "BlackBoxTests/WithSpanAsyncTests.swift")
        XCTAssertEqual(endEvent.source.function.description, "test_endEvent_carriesServiceInfoLevelCategoryAndSource()")
        XCTAssertEqual(endEvent.source.line, line)
    }

    // MARK: - Outcome

    func test_outcome_isSuccess_whenOperationReturns() async {
        await withSpan("Test") {
            await Task.yield()
        }
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .success)
    }

    func test_outcome_isFailureWithThrownError_whenOperationThrows() async {
        try? await withSpan("Test") {
            await Task.yield()
            throw AnakinKills.younglings(count: 11)
        }
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .failure)
        XCTAssertEqual(outcome?.error as? AnakinKills, .younglings(count: 11))
    }

    func test_doesNotLogError_whenOperationThrows() async {
        try? await withSpan("Test") {
            await Task.yield()
            throw AnakinKills.maceWindu
        }
        XCTAssertTrue(spy.errorEvents.isEmpty)
        XCTAssertTrue(spy.genericEvents.isEmpty)
    }

    // MARK: - Trace context

    func test_spanWithoutCurrentContext_isRoot() async throws {
        await withSpan("Test") {
            await Task.yield()
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertNil(trace.parentSpanID)
    }

    func test_operationRunsInContextOfStartEvent_beforeAndAfterSuspension() async throws {
        let (before, after) = await withSpan("Test") {
            let before = BlackBox.TraceContext.current
            await Task.yield()
            return (before, BlackBox.TraceContext.current)
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(before, trace)
        XCTAssertEqual(after, trace)
    }

    func test_endEvent_hasContextOfStartEvent() async throws {
        await withSpan("Test") {
            await Task.yield()
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.endEvents.first?.trace, trace)
    }

    func test_logAndErrorAfterSuspension_belongToSpan() async throws {
        await withSpan("Test") {
            await Task.yield()
            BlackBox.log("Inside")
            BlackBox.log(AnakinKills.maceWindu)
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, trace)
        XCTAssertEqual(spy.errorEvents.first?.trace, trace)
    }

    func test_logAfterRootSpan_hasNoTrace() async throws {
        await withSpan("Test") {
            await Task.yield()
        }
        BlackBox.log("After")
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_nestedSpan_isChildOfOuterSpan() async throws {
        await withSpan("Outer") {
            await withSpan("Inner") {
                await Task.yield()
            }
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let inner = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(inner.traceID, outer.traceID)
        XCTAssertEqual(inner.parentSpanID, outer.spanID)
        XCTAssertNotEqual(inner.spanID, outer.spanID)
    }

    func test_syncSpanInsideAsyncSpan_isChildOfIt() async throws {
        await withSpan("Outer") {
            await Task.yield()
            withSpan("Inner") {}
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let inner = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(inner.traceID, outer.traceID)
        XCTAssertEqual(inner.parentSpanID, outer.spanID)
    }

    func test_logAfterNestedSpan_belongsToOuterSpan() async throws {
        await withSpan("Outer") {
            await withSpan("Inner") {
                await Task.yield()
            }
            BlackBox.log("After inner")
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, outer)
    }

    func test_logAfterNestedSpanThrows_belongsToOuterSpan() async throws {
        await withSpan("Outer") {
            try? await withSpan("Inner") {
                await Task.yield()
                throw AnakinKills.maceWindu
            }
            BlackBox.log("After inner")
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, outer)
    }

    func test_spanInsideDetachedContext_startsNewTrace() async throws {
        await withSpan("Outer") {
            await BlackBox.TraceContext.withValue(nil) {
                await withSpan("New root") {
                    await Task.yield()
                }
            }
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let newRoot = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertNotEqual(newRoot.traceID, outer.traceID)
        XCTAssertNil(newRoot.parentSpanID)
    }

    // MARK: - Isolation of the caller

    @MainActor
    func test_operationStaysOnMainActorOfCaller() async {
        let state = MutableState()
        let returned = await withSpan("Test") {
            await Task.yield()
            state.value += 1
            XCTAssertTrue(isMainThread())
            return state
        }
        XCTAssertEqual(returned.value, 1)
    }

    func test_operationStaysOnActorOfCaller() async {
        let counter = Counter()
        let value = await counter.incrementInsideSpan()
        XCTAssertEqual(value, 1)
    }
}

/// Not `Sendable` on purpose: the operation may use it only while it stays on the actor of the caller
private final class MutableState {
    var value = 0
}

private actor Counter {
    private var value = 0

    func incrementInsideSpan() async -> Int {
        await withSpan("Increment") {
            await Task.yield()
            value += 1
            return value
        }
    }
}

/// `Thread.isMainThread` can't be read directly from asynchronous code
private func isMainThread() -> Bool {
    Thread.isMainThread
}
