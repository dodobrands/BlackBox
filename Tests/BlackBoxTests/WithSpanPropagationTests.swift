import XCTest
@testable import BlackBox

/// Where the span of `withSpan` follows the code and where it has to be carried by hand
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class WithSpanPropagationTests: LoggerSpyTestCase {
    // MARK: - Synchronous code

    func test_syncSpan_onThreadWithoutTask_coversLogsInsideAndNotAfter() throws {
        let finished = expectation(description: "Thread finished")
        Thread.detachNewThread {
            XCTAssertTrue(withUnsafeCurrentTask { $0 == nil }, "This thread must not run a task")
            withSpan("Test") {
                BlackBox.log("Inside")
            }
            BlackBox.log("After")
            finished.fulfill()
        }
        wait(for: [finished], timeout: waitTimeout)

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.map(\.trace), [span, nil])
    }

    func test_taskStartedInsideSyncSpan_inheritsSpanAfterSpanEnded() throws {
        let finished = expectation(description: "Task finished")
        let (spanEnded, signal) = AsyncStream<Void>.makeStream()

        withSpan("Sync") {
            Task {
                for await _ in spanEnded { break }
                BlackBox.log("After sync span")
                await withSpan("Async child") {
                    await Task.yield()
                }
                finished.fulfill()
            }
        }
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .logEnd], "Sync span must end before the task goes on")
        signal.yield()
        wait(for: [finished], timeout: waitTimeout)

        let syncSpan = try XCTUnwrap(spy.startEvents.first?.trace)
        let child = try XCTUnwrap(spy.startEvents.last?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, syncSpan)
        XCTAssertEqual(child.traceID, syncSpan.traceID)
        XCTAssertEqual(child.parentSpanID, syncSpan.spanID)
    }

    // MARK: - Leaving structured concurrency

    func test_detachedTask_losesSpan() async throws {
        await withSpan("Test") {
            await Task.detached {
                BlackBox.log("Detached")
            }.value
        }

        XCTAssertNotNil(spy.startEvents.first?.trace)
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_gcdBlock_losesSpan() async throws {
        await withSpan("Test") {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                DispatchQueue.global().async {
                    BlackBox.log("In GCD block")
                    continuation.resume()
                }
            }
        }

        XCTAssertNotNil(spy.startEvents.first?.trace)
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    func test_gcdBlock_keepsSpan_whenCapturedContextIsRestored() async throws {
        await withSpan("Test") {
            let captured = BlackBox.TraceContext.current
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                DispatchQueue.global().async {
                    BlackBox.TraceContext.withValue(captured) {
                        BlackBox.log("In GCD block")
                    }
                    continuation.resume()
                }
            }
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    func test_detachedTask_keepsSpan_whenCapturedContextIsRestored() async throws {
        await withSpan("Test") {
            let captured = BlackBox.TraceContext.current
            await Task.detached {
                await BlackBox.TraceContext.withValue(captured) {
                    await Task.yield()
                    BlackBox.log("Detached")
                }
            }.value
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    // MARK: - Structured concurrency

    func test_actorHop_keepsSpan() async throws {
        let hopper = Hopper()
        await withSpan("Test") {
            await hopper.log("On actor")
            BlackBox.log("Back from actor")
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.map(\.trace), [span, span])
    }

    func test_mainActorRun_keepsSpan() async throws {
        await withSpan("Test") {
            await MainActor.run {
                BlackBox.log("On main actor")
            }
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    func test_asyncLet_inheritsSpan() async throws {
        await withSpan("Test") {
            async let logged: Void = BlackBox.log("In async let")
            await logged
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    func test_taskGroupChild_inheritsSpan() async throws {
        await withSpan("Test") {
            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    BlackBox.log("In group child")
                }
            }
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    func test_unstructuredTaskInsideAsyncSpan_inheritsSpan() async throws {
        await withSpan("Test") {
            await Task {
                BlackBox.log("In task")
            }.value
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    // MARK: - Parallel spans

    func test_hundredParallelSpans_doNotMix() async throws {
        let count = 100
        await withTaskGroup(of: Void.self) { group in
            for index in 0 ..< count {
                group.addTask {
                    await withSpan("Parallel", userInfo: ["index": index]) {
                        try? await Task.sleep(nanoseconds: UInt64.random(in: 0 ... 2_000_000))
                        BlackBox.log("Inside", userInfo: ["index": index])
                    }
                }
            }
        }

        var spans: [Int: BlackBox.TraceContext] = [:]
        for startEvent in spy.startEvents {
            let index = try XCTUnwrap(startEvent.userInfo?["index"] as? Int)
            spans[index] = try XCTUnwrap(startEvent.trace)
        }
        XCTAssertEqual(spans.count, count)
        XCTAssertEqual(Set(spans.values.map(\.traceID)).count, count, "Every span must be the root of its own trace")

        XCTAssertEqual(spy.genericEvents.count, count)
        for event in spy.genericEvents {
            let index = try XCTUnwrap(event.userInfo?["index"] as? Int)
            XCTAssertEqual(event.trace, spans[index], "Log \(index) must belong to span \(index)")
        }

        XCTAssertEqual(spy.endEvents.count, count)
        for endEvent in spy.endEvents {
            XCTAssertEqual(endEvent.trace, endEvent.startEvent.trace)
        }
    }
}

private actor Hopper {
    func log(_ message: StaticString) {
        BlackBox.log(message)
    }
}
