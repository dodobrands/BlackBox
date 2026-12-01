import XCTest
@testable import BlackBox

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class EventTraceTests: LoggerSpyTestCase {
    private let context = BlackBox.TraceContext.stub(trace: 1, span: 2)
    private let otherContext = BlackBox.TraceContext.stub(trace: 3, span: 4, parent: 5)

    // MARK: - Generic event

    func test_genericEvent_outsideOfContext_hasNoTrace() throws {
        BlackBox.log("Test")
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_genericEvent_capturesCurrentContext() {
        BlackBox.TraceContext.withValue(context) {
            BlackBox.log("Test")
        }
        XCTAssertEqual(spy.genericEvents.first?.trace, context)
    }

    func test_genericEvent_levelInFuncName_outsideOfContext_hasNoTrace() {
        BlackBox.debug("Debug")
        BlackBox.info("Info")
        XCTAssertEqual(spy.genericEvents.map(\.trace), [nil, nil])
    }

    func test_genericEvent_levelInFuncName_capturesCurrentContext() {
        BlackBox.TraceContext.withValue(context) {
            BlackBox.debug("Debug")
            BlackBox.info("Info")
        }
        XCTAssertEqual(spy.genericEvents.map(\.trace), [context, context])
    }

    func test_genericEvent_createdManually_capturesCurrentContext() {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.GenericEvent("Test")
        }
        XCTAssertEqual(event.trace, context)
    }

    func test_genericEvent_explicitTrace_replacesCurrentContext() {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.GenericEvent("Test", trace: otherContext)
        }
        XCTAssertEqual(event.trace, otherContext)
    }

    func test_genericEvent_explicitNilTrace_dropsCurrentContext() {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.GenericEvent("Test", trace: nil)
        }
        XCTAssertNil(event.trace)
    }

    // MARK: - Error event

    func test_errorEvent_outsideOfContext_hasNoTrace() throws {
        BlackBox.log(AnakinKills.maceWindu)
        let event = try XCTUnwrap(spy.errorEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_errorEvent_capturesCurrentContext() {
        BlackBox.TraceContext.withValue(context) {
            BlackBox.log(AnakinKills.maceWindu)
        }
        XCTAssertEqual(spy.errorEvents.first?.trace, context)
    }

    func test_errorEvent_createdManually_capturesCurrentContext() {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.ErrorEvent(error: AnakinKills.maceWindu)
        }
        XCTAssertEqual(event.trace, context)
    }

    func test_errorEvent_explicitTrace_replacesCurrentContext() {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.ErrorEvent(error: AnakinKills.maceWindu, trace: otherContext)
        }
        XCTAssertEqual(event.trace, otherContext)
    }

    // MARK: - Start event

    func test_startEvent_outsideOfContext_isRootSpan() throws {
        let _ = BlackBox.logStart("Test")
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertNil(trace.parentSpanID)
    }

    func test_startEvent_outsideOfContext_startsNewTraceEachTime() throws {
        let first = try XCTUnwrap(BlackBox.logStart("First").trace)
        let second = try XCTUnwrap(BlackBox.logStart("Second").trace)
        XCTAssertNotEqual(first.traceID, second.traceID)
    }

    func test_startEvent_insideOfContext_isChildSpan() throws {
        BlackBox.TraceContext.withValue(context) {
            let _ = BlackBox.logStart("Test")
        }
        let trace = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(trace.traceID, context.traceID)
        XCTAssertEqual(trace.parentSpanID, context.spanID)
        XCTAssertNotEqual(trace.spanID, context.spanID)
    }

    func test_startEvent_levelInFuncName_isChildSpan() {
        BlackBox.TraceContext.withValue(context) {
            let _ = BlackBox.debugStart("Debug")
            let _ = BlackBox.infoStart("Info")
        }
        XCTAssertEqual(spy.startEvents.map(\.trace?.parentSpanID), [context.spanID, context.spanID])
    }

    func test_startEvent_createdManually_isChildSpan() throws {
        let event = BlackBox.TraceContext.withValue(context) {
            BlackBox.StartEvent("Test")
        }
        let trace = try XCTUnwrap(event.trace)
        XCTAssertEqual(trace.traceID, context.traceID)
        XCTAssertEqual(trace.parentSpanID, context.spanID)
        XCTAssertNotEqual(trace.spanID, context.spanID)
    }

    func test_startEvents_ofSameParent_getDifferentSpans() throws {
        let (first, second) = BlackBox.TraceContext.withValue(context) {
            (BlackBox.StartEvent("First").trace, BlackBox.StartEvent("Second").trace)
        }
        XCTAssertNotEqual(try XCTUnwrap(first).spanID, try XCTUnwrap(second).spanID)
    }

    func test_logStart_doesNotMakeItsSpanCurrent() {
        let current = BlackBox.TraceContext.withValue(context) {
            let _ = BlackBox.logStart("Test")
            return BlackBox.TraceContext.current
        }
        XCTAssertEqual(current, context)
    }

    func test_logBetweenLogStartAndLogEnd_belongsToOuterSpan() {
        BlackBox.TraceContext.withValue(context) {
            let measurement = BlackBox.logStart("Test")
            BlackBox.log("Inside measurement")
            BlackBox.logEnd(measurement)
        }
        XCTAssertEqual(spy.genericEvents.first?.trace, context)
    }

    // MARK: - End event

    func test_endEvent_hasTraceOfStartEvent() throws {
        let startEvent = BlackBox.TraceContext.withValue(context) {
            BlackBox.logStart("Test")
        }
        BlackBox.TraceContext.withValue(otherContext) {
            BlackBox.logEnd(startEvent)
        }
        let endTrace = try XCTUnwrap(spy.endEvents.first?.trace)
        XCTAssertEqual(endTrace, startEvent.trace)
    }

    func test_endEvent_createdManually_hasTraceOfStartEvent() throws {
        let startEvent = BlackBox.StartEvent("Test")
        let endEvent = BlackBox.TraceContext.withValue(otherContext) {
            BlackBox.EndEvent(startEvent: startEvent)
        }
        XCTAssertEqual(try XCTUnwrap(endEvent.trace), startEvent.trace)
    }

    func test_logEnd_hasNoOutcome() throws {
        BlackBox.logEnd(BlackBox.StartEvent("Test"))
        let endEvent = try XCTUnwrap(spy.endEvents.first)
        XCTAssertNil(endEvent.outcome)
    }

    func test_endEvent_keepsProvidedOutcome() {
        let endEvent = BlackBox.EndEvent(
            startEvent: BlackBox.StartEvent("Test"),
            outcome: .failure(AnakinKills.maceWindu)
        )
        guard case .failure(let error) = endEvent.outcome else {
            return XCTFail("Expected failure, got \(String(describing: endEvent.outcome))")
        }
        XCTAssertEqual(error as? AnakinKills, .maceWindu)
    }
}
