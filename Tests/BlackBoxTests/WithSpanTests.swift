import XCTest
@testable import BlackBox

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class WithSpanTests: LoggerSpyTestCase {
    // MARK: - Operation

    func test_returnsOperationResult() {
        let result = withSpan("Test") { "General Kenobi" }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_runsOperationExactlyOnce() {
        var runs = 0
        withSpan("Test") { runs += 1 }
        XCTAssertEqual(runs, 1)
    }

    func test_rethrowsOperationErrorUnchanged() {
        XCTAssertThrowsError(
            try withSpan("Test") { throw AnakinKills.younglings(count: 11) }
        ) { error in
            XCTAssertEqual(error as? AnakinKills, .younglings(count: 11))
        }
    }

    func test_runsThrowingOperationExactlyOnce() {
        var runs = 0
        try? withSpan("Test") {
            runs += 1
            throw AnakinKills.maceWindu
        }
        XCTAssertEqual(runs, 1)
    }

    // MARK: - Delivery

    func test_logsStartBeforeOperationAndEndAfterIt() {
        withSpan("Test") {
            BlackBox.log("Inside")
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .log, .logEnd])
    }

    func test_logsStartAndEndExactlyOnce_whenOperationThrows() {
        try? withSpan("Test") { throw AnakinKills.maceWindu }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
    }

    func test_eachLoggerReceivesExactlyOneStartAndOneEnd() {
        let secondSpy = LoggerSpy()
        BlackBox.instance = .init(loggers: [spy, secondSpy])

        withSpan("Test") {}

        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertEqual(secondSpy.calls.map(\.method), [.logStart, .logEnd])
    }

    func test_allLoggersReceiveSameEvents() throws {
        let secondSpy = LoggerSpy()
        BlackBox.instance = .init(loggers: [spy, secondSpy])

        withSpan("Test") {}

        XCTAssertTrue(try XCTUnwrap(spy.startEvents.first) === XCTUnwrap(secondSpy.startEvents.first))
        XCTAssertTrue(try XCTUnwrap(spy.endEvents.first) === XCTUnwrap(secondSpy.endEvents.first))
    }

    func test_endGoesToLoggersThatReceivedStart_whenInstanceIsReplacedDuringOperation() {
        let replacementSpy = LoggerSpy()

        withSpan("Test") {
            BlackBox.instance = .init(loggers: [replacementSpy])
        }

        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertTrue(replacementSpy.calls.isEmpty)
    }

    func test_endEventRefersToStartEvent() throws {
        withSpan("Test") {}
        let startEvent = try XCTUnwrap(spy.startEvents.first)
        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertTrue(endEvent.startEvent === startEvent)
    }

    func test_withoutLoggers_returnsOperationResult() {
        BlackBox.instance = .init(loggers: [])
        let result = withSpan("Test") { "General Kenobi" }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_withoutLoggers_rethrowsOperationError() {
        BlackBox.instance = .init(loggers: [])
        XCTAssertThrowsError(
            try withSpan("Test") { throw AnakinKills.maceWindu }
        ) { error in
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    // MARK: - Start event

    func test_startEvent_message() {
        withSpan("Test") {}
        XCTAssertEqual(spy.startEvents.first?.message, "Start: Test")
        XCTAssertEqual(spy.startEvents.first?.rawMessage.description, "Test")
    }

    func test_startEvent_userInfo() {
        withSpan("Test", userInfo: ["name": "Kenobi"]) {}
        XCTAssertEqual(spy.startEvents.first?.userInfo as? [String: String], ["name": "Kenobi"])
    }

    func test_startEvent_serviceInfo() {
        withSpan("Test", serviceInfo: Lightsaber(color: "purple")) {}
        XCTAssertEqual(spy.startEvents.first?.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
    }

    func test_startEvent_level() {
        withSpan("Test", level: .warning) {}
        XCTAssertEqual(spy.startEvents.first?.level, .warning)
    }

    func test_startEvent_defaultLevel() {
        withSpan("Test") {}
        XCTAssertEqual(spy.startEvents.first?.level, .debug)
    }

    func test_startEvent_category() {
        withSpan("Test", category: "Analytics") {}
        XCTAssertEqual(spy.startEvents.first?.category, "Analytics")
    }

    func test_startEvent_source() {
        let line: UInt = #line + 1
        withSpan("Test") {}
        let source = spy.startEvents.first?.source
        XCTAssertEqual(source?.fileID.description, "BlackBoxTests/WithSpanTests.swift")
        XCTAssertEqual(source?.function.description, "test_startEvent_source()")
        XCTAssertEqual(source?.line, line)
    }

    func test_startEvent_hasNoParentEvent() throws {
        withSpan("Outer") {
            withSpan("Inner") {}
        }
        XCTAssertEqual(spy.startEvents.map(\.parentEvent), [nil, nil])
    }

    // MARK: - End event

    func test_endEvent_message() {
        withSpan("Test") {}
        XCTAssertEqual(spy.endEvents.first?.message, "End: Test")
    }

    func test_endEvent_serviceInfo() {
        withSpan("Test", serviceInfo: Lightsaber(color: "purple")) {}
        XCTAssertEqual(spy.endEvents.first?.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
    }

    func test_endEvent_level() {
        withSpan("Test", level: .warning) {}
        XCTAssertEqual(spy.endEvents.first?.level, .warning)
    }

    func test_endEvent_category() {
        withSpan("Test", category: "Analytics") {}
        XCTAssertEqual(spy.endEvents.first?.category, "Analytics")
    }

    func test_endEvent_hasNoUserInfo() throws {
        withSpan("Test", userInfo: ["name": "Kenobi"]) {}
        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertNil(endEvent.userInfo)
    }

    func test_endEvent_source() {
        let line: UInt = #line + 1
        withSpan("Test") {}
        let source = spy.endEvents.first?.source
        XCTAssertEqual(source?.fileID.description, "BlackBoxTests/WithSpanTests.swift")
        XCTAssertEqual(source?.function.description, "test_endEvent_source()")
        XCTAssertEqual(source?.line, line)
    }

    // MARK: - Outcome

    func test_outcome_isSuccess_whenOperationReturns() {
        withSpan("Test") {}
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .success)
    }

    func test_outcome_isFailureWithThrownError_whenOperationThrows() {
        try? withSpan("Test") { throw AnakinKills.younglings(count: 11) }
        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .failure)
        XCTAssertEqual(outcome?.error as? AnakinKills, .younglings(count: 11))
    }

    func test_doesNotLogError_whenOperationThrows() {
        try? withSpan("Test") { throw AnakinKills.maceWindu }
        XCTAssertTrue(spy.errorEvents.isEmpty)
        XCTAssertTrue(spy.genericEvents.isEmpty)
    }

    // MARK: - Trace context

    func test_spanWithoutCurrentContext_isRoot() throws {
        withSpan("Test") {}
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertNil(trace.parentSpanID)
    }

    func test_operationRunsInContextOfStartEvent() throws {
        let current = withSpan("Test") { BlackBox.TraceContext.current }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(current, trace)
    }

    func test_endEvent_hasContextOfStartEvent() throws {
        withSpan("Test") {}
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.endEvents.first?.trace, trace)
    }

    func test_logInsideOperation_belongsToSpan() throws {
        withSpan("Test") {
            BlackBox.log("Inside")
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, trace)
    }

    func test_errorInsideOperation_belongsToSpan() throws {
        withSpan("Test") {
            BlackBox.log(AnakinKills.maceWindu)
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.errorEvents.first?.trace, trace)
    }

    func test_debugAndInfoInsideOperation_belongToSpan() throws {
        withSpan("Test") {
            BlackBox.debug("Debug")
            BlackBox.info("Info")
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.map(\.trace), [trace, trace])
    }

    func test_logAfterRootSpan_hasNoTrace() throws {
        withSpan("Test") {}
        BlackBox.log("After")
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_nestedSpan_isChildOfOuterSpan() throws {
        withSpan("Outer") {
            withSpan("Inner") {}
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let inner = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(inner.traceID, outer.traceID)
        XCTAssertEqual(inner.parentSpanID, outer.spanID)
        XCTAssertNotEqual(inner.spanID, outer.spanID)
    }

    func test_logInsideNestedSpan_belongsToNestedSpan() throws {
        withSpan("Outer") {
            withSpan("Inner") {
                BlackBox.log("Inside inner")
            }
        }
        let inner = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, inner)
    }

    func test_logAfterNestedSpan_belongsToOuterSpan() throws {
        withSpan("Outer") {
            withSpan("Inner") {}
            BlackBox.log("After inner")
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, outer)
    }

    func test_logAfterNestedSpanThrows_belongsToOuterSpan() throws {
        withSpan("Outer") {
            try? withSpan("Inner") { throw AnakinKills.maceWindu }
            BlackBox.log("After inner")
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, outer)
    }

    func test_logStartInsideSpan_isChildOfSpanAndNotCurrent() throws {
        let current = withSpan("Outer") {
            let measurement = BlackBox.logStart("Measurement")
            BlackBox.logEnd(measurement)
            return BlackBox.TraceContext.current
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let measurement = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(measurement.traceID, outer.traceID)
        XCTAssertEqual(measurement.parentSpanID, outer.spanID)
        XCTAssertEqual(current, outer)
    }

    func test_spanInsideDetachedContext_startsNewTrace() throws {
        withSpan("Outer") {
            BlackBox.TraceContext.withValue(nil) {
                withSpan("New root") {}
            }
        }
        let outer = try XCTUnwrap(spy.startEvents.first?.trace)
        let newRoot = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertNotEqual(newRoot.traceID, outer.traceID)
        XCTAssertNil(newRoot.parentSpanID)
    }
}
