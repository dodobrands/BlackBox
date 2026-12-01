import XCTest
@testable import BlackBox
@testable import ExampleModule

/// Runs code from the Tracing article. `ExampleModule` imports nothing but BlackBox.
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class TracingExamplesTests: LoggerSpyTestCase {
    // MARK: - Asynchronous operation

    func test_menuService_returnsLoadedMenu() async throws {
        let service = MenuService(fetchMenu: { Menu(items: ["Pepperoni"]) })
        let menu = try await service.loadMenu()
        XCTAssertEqual(menu.items, ["Pepperoni"])
    }

    func test_menuService_measuresLoadingAsInfoSpan() async throws {
        let service = MenuService(fetchMenu: { Menu(items: []) })
        _ = try await service.loadMenu()

        let startEvent = try XCTUnwrap(spy.startEvents.first)
        XCTAssertEqual(startEvent.rawMessage.description, "Load menu")
        XCTAssertEqual(startEvent.level, .info)
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .success)
    }

    func test_menuService_logBelongsToSpan() async throws {
        let service = MenuService(fetchMenu: { Menu(items: []) })
        _ = try await service.loadMenu()

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        let log = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertEqual(log.message, "Loading menu")
        XCTAssertEqual(log.trace, span)
    }

    func test_menuService_spanOfFailedLoadingEndsWithFailure() async {
        let service = MenuService(fetchMenu: { throw ExampleError.taskFailed })
        do {
            _ = try await service.loadMenu()
            XCTFail("Expected the loading error")
        } catch {
            XCTAssertEqual(error as? ExampleError, .taskFailed)
        }

        let outcome = spy.endEvents.first?.outcome
        XCTAssertEqual(outcome?.kind, .failure)
        XCTAssertEqual(outcome?.error as? ExampleError, .taskFailed)
    }

    // MARK: - Synchronous code that starts a task
    
    @MainActor
    func test_payButton_taskBelongsToSpanOfTap() async throws {
        let button = PayButton(checkout: {})
        
        button.didTap()
        await button.checkoutTask?.value
        
        let tap = try XCTUnwrap(startEvent(named: "Pay tap").trace)
        let checkout = try XCTUnwrap(startEvent(named: "Checkout").trace)
        XCTAssertNil(tap.parentSpanID)
        XCTAssertEqual(checkout.traceID, tap.traceID)
        XCTAssertEqual(checkout.parentSpanID, tap.spanID)
    }
    
    @MainActor
    func test_payButton_logBelongsToSpanOfTap() async throws {
        let button = PayButton(checkout: {})
        
        button.didTap()
        await button.checkoutTask?.value
        
        let tap = try XCTUnwrap(startEvent(named: "Pay tap").trace)
        let log = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertEqual(log.message, "Pay tapped")
        XCTAssertEqual(log.trace, tap)
    }
    
    @MainActor
    func test_payButton_logsErrorOfFailedCheckoutInSpanOfTap() async throws {
        let button = PayButton(checkout: { throw ExampleError.taskFailed })
        
        button.didTap()
        await button.checkoutTask?.value
        
        let tap = try XCTUnwrap(startEvent(named: "Pay tap").trace)
        let errorEvent = try XCTUnwrap(spy.errorEvents.first)
        XCTAssertEqual(errorEvent.error as? ExampleError, .taskFailed)
        XCTAssertEqual(errorEvent.trace, tap)
        XCTAssertEqual(spy.endEvents.last?.outcome?.kind, .failure)
    }
    
    @MainActor
    func test_payButton_doesNotLogErrorOfCancelledCheckout() async throws {
        let (started, signal) = AsyncStream<Void>.makeStream()
        let button = PayButton(checkout: {
            signal.yield()
            do {
                try await Task.sleep(nanoseconds: 5_000_000_000)
            } catch {
                throw ExampleError.taskFailed
            }
        })
        
        button.didTap()
        for await _ in started { break }
        button.checkoutTask?.cancel()
        await button.checkoutTask?.value
        
        XCTAssertEqual(spy.endEvents.last?.outcome?.kind, .cancellation)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
    
    @MainActor
    func test_payButton_doesNotLogCancellationErrorOfAnotherTask() async throws {
        let button = PayButton(checkout: { throw CancellationError() })
        
        button.didTap()
        await button.checkoutTask?.value
        
        XCTAssertEqual(spy.endEvents.last?.outcome?.kind, .cancellation)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
    
    // MARK: - Errors and cancellation
    
    func test_checkoutService_logsErrorOfFailedCheckout() async throws {
        let service = CheckoutService(checkout: { throw ExampleError.taskFailed })
        await service.pay()
        
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .failure)
        let errorEvent = try XCTUnwrap(spy.errorEvents.first)
        XCTAssertEqual(errorEvent.error as? ExampleError, .taskFailed)
    }
    
    func test_checkoutService_doesNotLogErrorOfCancelledCheckout() async {
        let (started, signal) = AsyncStream<Void>.makeStream()
        let service = CheckoutService(checkout: {
            signal.yield()
            try await Task.sleep(nanoseconds: 5_000_000_000)
        })
        
        let task = Task { await service.pay() }
        for await _ in started { break }
        task.cancel()
        await task.value
        
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
    
    func test_checkoutService_doesNotLogDomainErrorOfCancelledCheckout() async {
        let (started, signal) = AsyncStream<Void>.makeStream()
        let service = CheckoutService(checkout: {
            signal.yield()
            do {
                try await Task.sleep(nanoseconds: 5_000_000_000)
            } catch {
                throw ExampleError.taskFailed
            }
        })
        
        let task = Task { await service.pay() }
        for await _ in started { break }
        task.cancel()
        await task.value
        
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
    
    func test_checkoutService_doesNotLogErrorOfSeparatelyCancelledTask() async {
        let service = CheckoutService(checkout: {
            let other = Task {
                try await Task.sleep(nanoseconds: 5_000_000_000)
            }
            other.cancel()
            try await other.value
        })
        await service.pay()
        
        XCTAssertFalse(Task.isCancelled, "Only the awaited task is cancelled")
        XCTAssertEqual(spy.endEvents.first?.outcome?.kind, .cancellation)
        XCTAssertTrue(spy.errorEvents.isEmpty)
    }
    
    // MARK: - Testing with scoped loggers
    
    func test_menuService_logsInsideOfSpan_withScopedLogger() async throws {
        let logger = LoggerSpy()
        
        try await withLoggers([logger]) {
            _ = try await MenuService(fetchMenu: { Menu(items: []) }).loadMenu()
        }
        
        let span = try XCTUnwrap(logger.startEvents.first?.trace)
        XCTAssertEqual(logger.genericEvents.first?.trace, span)
        XCTAssertTrue(spy.calls.isEmpty, "Scoped logger must receive the logs instead of the global one")
    }
    
    // MARK: - Completion handler

    func test_addressLoader_keepsSpanOpenUntilGeocoderAnswers() {
        let geocoder = ManualGeocoder()
        let loader = AddressLoader(geocoder: geocoder)

        loader.loadAddress {}
        XCTAssertEqual(spy.calls.map(\.method), [.logStart], "Span must not end before the geocoder answers")

        geocoder.answer("Tatooine")
        XCTAssertEqual(spy.calls.map(\.method), [.logStart, .log, .logEnd])
    }

    func test_addressLoader_logInCompletionHandlerBelongsToSpan() throws {
        let geocoder = ManualGeocoder()
        let loader = AddressLoader(geocoder: geocoder)

        loader.loadAddress {}
        XCTAssertNil(BlackBox.TraceContext.current, "The geocoder answers outside of the span")
        geocoder.answer("Tatooine")

        let span = try XCTUnwrap(startEvent(named: "Load address").trace)
        let log = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertEqual(log.message, "Address loaded")
        XCTAssertEqual(log.userInfo?["address"] as? String, "Tatooine")
        XCTAssertEqual(log.trace, span)
    }

    func test_addressLoader_callsCompletionAfterSpanEnded() {
        let geocoder = ManualGeocoder()
        let loader = AddressLoader(geocoder: geocoder)
        let spy = spy
        var callsAtCompletion: [[LoggerSpy.Method]] = []

        loader.loadAddress {
            callsAtCompletion.append(spy.calls.map(\.method))
        }
        XCTAssertTrue(callsAtCompletion.isEmpty, "Completion must wait for the geocoder")

        geocoder.answer("Tatooine")
        XCTAssertEqual(callsAtCompletion, [[.logStart, .log, .logEnd]])
    }

    func test_addressLoader_measuresOnDefaultLevelOfWithSpan() throws {
        let geocoder = ManualGeocoder()
        AddressLoader(geocoder: geocoder).loadAddress {}
        geocoder.answer("Tatooine")
        withSpan("Reference") {}

        let level = try startEvent(named: "Load address").level
        XCTAssertEqual(level, try startEvent(named: "Reference").level)
    }

    // MARK: - New trace

    func test_pushHandler_startsNewTraceInsideOfSpan() throws {
        withSpan("Outer") {
            PushHandler().handlePush()
        }

        let outer = try XCTUnwrap(startEvent(named: "Outer").trace)
        let push = try XCTUnwrap(startEvent(named: "Handle push").trace)
        XCTAssertNotEqual(push.traceID, outer.traceID)
        XCTAssertNil(push.parentSpanID)
    }

    // MARK: - Traceparent header

    func test_traceparent_insideOfSpan_carriesIDsOfSpan() throws {
        var request = URLRequest(url: try XCTUnwrap(URL(string: "https://example.com")))
        withSpan("Request") {
            addTraceparent(to: &request)
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        let header = try XCTUnwrap(request.value(forHTTPHeaderField: "traceparent"))
        XCTAssertEqual(header, "00-\(span.traceID.description)-\(span.spanID.description)-01")
        XCTAssertNotNil(
            header.range(of: "^00-[0-9a-f]{32}-[0-9a-f]{16}-01$", options: .regularExpression),
            "\(header) doesn't follow W3C Trace Context"
        )
    }

    func test_traceparent_outsideOfSpan_isNotAdded() throws {
        var request = URLRequest(url: try XCTUnwrap(URL(string: "https://example.com")))
        addTraceparent(to: &request)
        XCTAssertNil(request.value(forHTTPHeaderField: "traceparent"))
    }

    // MARK: - Name conflict

    func test_orderTracker_logsNextToLocalNamedLog() {
        OrderTracker().trackOrder()
        XCTAssertEqual(spy.genericEvents.map(\.message), ["Tracking order", "Order tracked"])
        XCTAssertEqual(spy.genericEvents.map(\.level), [.info, .info])
    }

    // MARK: - Availability check
    
    func test_menuParser_measuresParsingWhereSpansAreAvailable() {
        let parser = MenuParser()
        parser.parse()
        
        XCTAssertEqual(parser.parsedMenus, 1)
        XCTAssertEqual(spy.startEvents.map(\.rawMessage.description), ["Parse menu"])
        XCTAssertEqual(spy.endEvents.count, 1)
    }
    
    // MARK: - Logger that reads trace context

    func test_traceLogger_printsIDsOfSpanForEveryEventInsideOfIt() throws {
        var lines: [String] = []
        let logger = TraceLogger { lines.append($0) }

        withLoggers([logger, spy]) {
            log(info: "Before")
            withSpan("Outer") {
                log(info: "Inside outer")
                try? withSpan("Inner") {
                    log(error: AnakinKills.maceWindu)
                    throw AnakinKills.maceWindu
                }
            }
        }

        let outer = try XCTUnwrap(startEvent(named: "Outer").trace)
        let inner = try XCTUnwrap(startEvent(named: "Inner").trace)
        XCTAssertEqual(lines, [
            "Before",
            "Start: Outer trace=\(outer.traceID) span=\(outer.spanID)",
            "Inside outer trace=\(outer.traceID) span=\(outer.spanID)",
            "Start: Inner trace=\(outer.traceID) span=\(inner.spanID) parent=\(outer.spanID)",
            "AnakinKills.maceWindu trace=\(outer.traceID) span=\(inner.spanID) parent=\(outer.spanID)",
            "End: Inner trace=\(outer.traceID) span=\(inner.spanID) parent=\(outer.spanID) failed",
            "End: Outer trace=\(outer.traceID) span=\(outer.spanID) succeeded",
        ])
    }

    func test_traceLogger_printsCancelledSpan() async {
        let lines = await Task { () -> [String] in
            var lines: [String] = []
            let logger = TraceLogger { lines.append($0) }
            withUnsafeCurrentTask { $0?.cancel() }
            await withLoggers([logger]) {
                try? await withSpan("Cancelled") {
                    try await Task.sleep(nanoseconds: 5_000_000_000)
                }
            }
            return lines
        }.value

        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines.last?.hasSuffix(" cancelled"), true, "\(lines)")
    }

    func test_traceLogger_printsMeasurementEndedManually() throws {
        var lines: [String] = []
        let logger = TraceLogger { lines.append($0) }

        withLoggers([logger, spy]) {
            BlackBox.logEnd(BlackBox.logStart("Measurement"))
        }

        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(lines.last, "End: Measurement trace=\(span.traceID) span=\(span.spanID) ended")
    }

    // MARK: - Helpers

    private func startEvent(named name: String) throws -> BlackBox.StartEvent {
        try XCTUnwrap(
            spy.startEvents.first { $0.rawMessage.description == name },
            "No span named \(name)"
        )
    }
}

/// Answers when the test tells it to, like a network client that calls back later
private final class ManualGeocoder: Geocoder {
    private var completion: ((String) -> Void)?

    func address(completion: @escaping (String) -> Void) {
        self.completion = completion
    }

    func answer(_ address: String) {
        completion?(address)
    }
}
