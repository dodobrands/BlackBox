import XCTest
@testable import BlackBox

/// `spy` listens to the global instance, `scopedSpy` is the one handed to `withLoggers`
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class WithLoggersTests: LoggerSpyTestCase {
    private let scopedSpy = LoggerSpy()

    // MARK: - Operation

    func test_returnsOperationResult() {
        let result = withLoggers([scopedSpy]) { "General Kenobi" }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_rethrowsOperationError() {
        XCTAssertThrowsError(
            try withLoggers([scopedSpy]) { throw AnakinKills.maceWindu }
        ) { error in
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    func test_async_returnsOperationResult() async {
        let result = await withLoggers([scopedSpy]) {
            await Task.yield()
            return "General Kenobi"
        }
        XCTAssertEqual(result, "General Kenobi")
    }

    func test_async_rethrowsOperationError() async {
        do {
            try await withLoggers([scopedSpy]) {
                await Task.yield()
                throw AnakinKills.maceWindu
            }
            XCTFail("Expected the operation error")
        } catch {
            XCTAssertEqual(error as? AnakinKills, .maceWindu)
        }
    }

    // MARK: - Scope

    func test_scopedLoggers_receiveLogsOfOperation() {
        withLoggers([scopedSpy]) {
            BlackBox.log("Test")
        }
        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["Test"])
    }

    func test_globalLoggers_doNotReceiveLogsOfOperation() {
        withLoggers([scopedSpy]) {
            BlackBox.log("Test")
        }
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_globalLoggers_receiveLogsAfterOperation() {
        withLoggers([scopedSpy]) {}
        BlackBox.log("After")

        XCTAssertEqual(spy.genericEvents.map(\.message), ["After"])
        XCTAssertTrue(scopedSpy.calls.isEmpty)
    }

    func test_globalLoggers_receiveLogsAfterOperationThrows() {
        try? withLoggers([scopedSpy]) { throw AnakinKills.maceWindu }
        BlackBox.log("After")

        XCTAssertEqual(spy.genericEvents.map(\.message), ["After"])
        XCTAssertTrue(scopedSpy.calls.isEmpty)
    }

    func test_allScopedLoggers_receiveLogsOfOperation() {
        let secondScopedSpy = LoggerSpy()
        withLoggers([scopedSpy, secondScopedSpy]) {
            BlackBox.log("Test")
        }
        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["Test"])
        XCTAssertEqual(secondScopedSpy.genericEvents.map(\.message), ["Test"])
    }

    func test_emptyLoggers_silenceOperation() {
        withLoggers([]) {
            BlackBox.log("Test")
        }
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_nestedScope_replacesOuterScopeAndRestoresIt() {
        let innerSpy = LoggerSpy()
        withLoggers([scopedSpy]) {
            BlackBox.log("Before inner")
            withLoggers([innerSpy]) {
                BlackBox.log("Inner")
            }
            BlackBox.log("After inner")
        }
        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["Before inner", "After inner"])
        XCTAssertEqual(innerSpy.genericEvents.map(\.message), ["Inner"])
    }

    func test_scopedLoggers_winOverInstanceAssignedInsideOperation() {
        let replacementSpy = LoggerSpy()
        withLoggers([scopedSpy]) {
            BlackBox.instance = .init(loggers: [replacementSpy])
            BlackBox.log("Test")
        }
        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["Test"])
        XCTAssertTrue(replacementSpy.calls.isEmpty)
    }

    // MARK: - Covered API

    func test_scopeCoversEveryStaticMethod() {
        withLoggers([scopedSpy]) {
            BlackBox.log("Log")
            BlackBox.log(AnakinKills.maceWindu)
            let measurement = BlackBox.logStart("Measurement")
            BlackBox.logStart(BlackBox.StartEvent("Manual start"))
            BlackBox.logEnd(measurement)
            BlackBox.logEnd(BlackBox.EndEvent(startEvent: measurement))
            BlackBox.debug("Debug")
            BlackBox.info("Info")
            let _ = BlackBox.debugStart("Debug measurement")
            let _ = BlackBox.infoStart("Info measurement")
        }

        XCTAssertEqual(
            scopedSpy.calls.map(\.method),
            [.log, .logError, .logStart, .logStart, .logEnd, .logEnd, .log, .log, .logStart, .logStart]
        )
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_scopeCoversLogFunctions() {
        withLoggers([scopedSpy]) {
            log(info: "Info")
            log(error: AnakinKills.maceWindu)
        }

        XCTAssertEqual(scopedSpy.calls.map(\.method), [.log, .logError])
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_scopeCoversSpan() {
        withLoggers([scopedSpy]) {
            withSpan("Span") {}
        }

        XCTAssertEqual(scopedSpy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_scopeCoversAsyncSpan() async {
        await withLoggers([scopedSpy]) {
            await withSpan("Span") {
                await Task.yield()
            }
        }

        XCTAssertEqual(scopedSpy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_spanStartedInOuterScope_endsInOuterScope() {
        let innerSpy = LoggerSpy()
        withLoggers([scopedSpy]) {
            withSpan("Span") {
                withLoggers([innerSpy]) {
                    BlackBox.log("Inner")
                }
            }
        }

        XCTAssertEqual(scopedSpy.calls.map(\.method), [.logStart, .logEnd])
        XCTAssertEqual(innerSpy.calls.map(\.method), [.log])
    }

    // MARK: - Concurrency

    func test_async_scopedLoggers_receiveLogsAfterSuspension() async {
        await withLoggers([scopedSpy]) {
            await Task.yield()
            BlackBox.log("Test")
        }

        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["Test"])
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_async_globalLoggers_receiveLogsAfterOperation() async {
        await withLoggers([scopedSpy]) {
            await Task.yield()
        }
        BlackBox.log("After")

        XCTAssertEqual(spy.genericEvents.map(\.message), ["After"])
        XCTAssertTrue(scopedSpy.calls.isEmpty)
    }

    func test_taskStartedInsideScope_keepsScopedLoggers() async {
        await withLoggers([scopedSpy]) {
            await Task {
                BlackBox.log("In task")
            }.value
        }

        XCTAssertEqual(scopedSpy.genericEvents.map(\.message), ["In task"])
        XCTAssertTrue(spy.calls.isEmpty)
    }

    func test_detachedTask_usesGlobalLoggers() async {
        await withLoggers([scopedSpy]) {
            await Task.detached {
                BlackBox.log("Detached")
            }.value
        }

        XCTAssertEqual(spy.genericEvents.map(\.message), ["Detached"])
        XCTAssertTrue(scopedSpy.calls.isEmpty)
    }

    func test_parallelScopes_receiveOnlyTheirOwnLogs() async {
        let count = 50
        let seenByScope = await withTaskGroup(of: (index: Int, seen: [Int]).self) { group in
            for index in 0 ..< count {
                group.addTask {
                    let ownSpy = LoggerSpy()
                    await withLoggers([ownSpy]) {
                        BlackBox.log("Before", userInfo: ["index": index])
                        try? await Task.sleep(nanoseconds: UInt64.random(in: 0 ... 2_000_000))
                        BlackBox.info("After", userInfo: ["index": index])
                    }
                    return (index, ownSpy.genericEvents.compactMap { $0.userInfo?["index"] as? Int })
                }
            }
            var seenByScope: [Int: [Int]] = [:]
            for await result in group {
                seenByScope[result.index] = result.seen
            }
            return seenByScope
        }

        XCTAssertEqual(seenByScope.count, count)
        for (index, seen) in seenByScope {
            XCTAssertEqual(seen, [index, index], "Scope \(index) must receive its own two logs and nothing else")
        }
        XCTAssertTrue(spy.calls.isEmpty)
    }
}
