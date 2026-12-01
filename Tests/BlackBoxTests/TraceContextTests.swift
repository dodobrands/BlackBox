import XCTest
@testable import BlackBox

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class TraceContextTests: XCTestCase {
    private let context = BlackBox.TraceContext(
        traceID: BlackBox.TraceID(high: 1, low: 2),
        spanID: BlackBox.SpanID(rawValue: 3),
        parentSpanID: nil
    )
    private let otherContext = BlackBox.TraceContext(
        traceID: BlackBox.TraceID(high: 4, low: 5),
        spanID: BlackBox.SpanID(rawValue: 6),
        parentSpanID: BlackBox.SpanID(rawValue: 7)
    )

    // MARK: - Current context

    func test_current_isNilOutsideAnyScope() {
        XCTAssertNil(BlackBox.TraceContext.current)
    }

    func test_withValue_bindsContextForOperation() {
        let seen = BlackBox.TraceContext.withValue(context) {
            BlackBox.TraceContext.current
        }
        XCTAssertEqual(seen, context)
    }

    func test_withValue_restoresNilAfterOperation() {
        BlackBox.TraceContext.withValue(context) {}
        XCTAssertNil(BlackBox.TraceContext.current)
    }

    func test_withValue_restoresOuterContextAfterNestedOperation() {
        let seen = BlackBox.TraceContext.withValue(context) {
            BlackBox.TraceContext.withValue(otherContext) {}
            return BlackBox.TraceContext.current
        }
        XCTAssertEqual(seen, context)
    }

    func test_withValue_restoresOuterContextAfterNestedOperationThrows() {
        let seen = BlackBox.TraceContext.withValue(context) {
            try? BlackBox.TraceContext.withValue(otherContext) { throw AnakinKills.maceWindu }
            return BlackBox.TraceContext.current
        }
        XCTAssertEqual(seen, context)
    }

    func test_withValue_nil_hidesOuterContext() {
        let seen = BlackBox.TraceContext.withValue(context) {
            BlackBox.TraceContext.withValue(nil) {
                BlackBox.TraceContext.current
            }
        }
        XCTAssertNil(seen)
    }

    func test_withValue_rethrowsOperationError() {
        XCTAssertThrowsError(
            try BlackBox.TraceContext.withValue(context) { throw AnakinKills.maceWindu }
        ) { error in
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    func test_withValue_async_keepsContextAfterSuspension() async {
        let seen = await BlackBox.TraceContext.withValue(context) {
            await Task.yield()
            return BlackBox.TraceContext.current
        }
        XCTAssertEqual(seen, context)
    }

    func test_withValue_async_restoresOuterContextAfterOperation() async {
        let seen = await BlackBox.TraceContext.withValue(context) {
            await BlackBox.TraceContext.withValue(otherContext) {
                await Task.yield()
            }
            return BlackBox.TraceContext.current
        }
        XCTAssertEqual(seen, context)
    }

    func test_withValue_async_rethrowsOperationError() async {
        do {
            try await BlackBox.TraceContext.withValue(context) {
                await Task.yield()
                throw AnakinKills.maceWindu
            }
            XCTFail("Expected the operation error")
        } catch {
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    // MARK: - Child context

    func test_child_withoutParent_hasNoParentSpan() {
        XCTAssertNil(BlackBox.TraceContext.child(of: nil).parentSpanID)
    }

    func test_child_withoutParent_startsNewTraceEachTime() {
        XCTAssertNotEqual(
            BlackBox.TraceContext.child(of: nil).traceID,
            BlackBox.TraceContext.child(of: nil).traceID
        )
    }

    func test_child_ofParent_staysInParentTrace() {
        XCTAssertEqual(BlackBox.TraceContext.child(of: otherContext).traceID, otherContext.traceID)
    }

    func test_child_ofParent_pointsToParentSpan() {
        XCTAssertEqual(BlackBox.TraceContext.child(of: otherContext).parentSpanID, otherContext.spanID)
    }

    func test_child_ofParent_getsOwnSpanIDEachTime() {
        let first = BlackBox.TraceContext.child(of: otherContext)
        let second = BlackBox.TraceContext.child(of: otherContext)
        XCTAssertNotEqual(first.spanID, otherContext.spanID)
        XCTAssertNotEqual(first.spanID, second.spanID)
    }
}
