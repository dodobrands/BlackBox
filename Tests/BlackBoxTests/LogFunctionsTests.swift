import XCTest
@testable import BlackBox

final class LogFunctionsTests: LoggerSpyTestCase {
    // MARK: - log(info:)

    func test_logInfo_isDeliveredOnceAsGenericEvent() {
        log(info: "Test")
        XCTAssertEqual(spy.calls.map(\.method), [.log])
    }

    func test_logInfo_message() {
        log(info: "Test")
        XCTAssertEqual(spy.genericEvents.first?.message, "Test")
    }

    func test_logInfo_level() {
        log(info: "Test")
        XCTAssertEqual(spy.genericEvents.first?.level, .info)
    }

    func test_logInfo_userInfo() {
        log(info: "Test", userInfo: ["name": "Kenobi"])
        XCTAssertEqual(spy.genericEvents.first?.userInfo as? [String: String], ["name": "Kenobi"])
    }

    func test_logInfo_serviceInfo() {
        log(info: "Test", serviceInfo: Lightsaber(color: "purple"))
        XCTAssertEqual(spy.genericEvents.first?.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
    }

    func test_logInfo_category() {
        log(info: "Test", category: "Analytics")
        XCTAssertEqual(spy.genericEvents.first?.category, "Analytics")
    }

    func test_logInfo_source() {
        let line: UInt = #line + 1
        log(info: "Test")
        let source = spy.genericEvents.first?.source
        XCTAssertEqual(source?.fileID.description, "BlackBoxTests/LogFunctionsTests.swift")
        XCTAssertEqual(source?.module, "BlackBoxTests")
        XCTAssertEqual(source?.function.description, "test_logInfo_source()")
        XCTAssertEqual(source?.line, line)
    }

    func test_logInfo_outsideOfSpan_hasNoTrace() throws {
        log(info: "Test")
        let event = try XCTUnwrap(spy.genericEvents.first)
        XCTAssertNil(event.trace)
    }

    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    func test_logInfo_insideSpan_belongsToSpan() throws {
        withSpan("Span") {
            log(info: "Test")
        }
        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.genericEvents.first?.trace, span)
    }

    // MARK: - log(error:)

    func test_logError_isDeliveredOnceAsErrorEvent() {
        log(error: AnakinKills.maceWindu)
        XCTAssertEqual(spy.calls.map(\.method), [.logError])
    }

    func test_logError_error() {
        log(error: AnakinKills.younglings(count: 11))
        XCTAssertEqual(spy.errorEvents.first?.error as? AnakinKills, .younglings(count: 11))
    }

    func test_logError_message() {
        log(error: AnakinKills.maceWindu)
        XCTAssertEqual(spy.errorEvents.first?.message, "AnakinKills.maceWindu")
    }

    func test_logError_level() {
        log(error: AnakinKills.maceWindu)
        XCTAssertEqual(spy.errorEvents.first?.level, .error)
    }

    func test_logError_serviceInfo() {
        log(error: AnakinKills.maceWindu, serviceInfo: Lightsaber(color: "purple"))
        XCTAssertEqual(spy.errorEvents.first?.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
    }

    func test_logError_category() {
        log(error: AnakinKills.maceWindu, category: "Analytics")
        XCTAssertEqual(spy.errorEvents.first?.category, "Analytics")
    }

    func test_logError_source() {
        let line: UInt = #line + 1
        log(error: AnakinKills.maceWindu)
        let source = spy.errorEvents.first?.source
        XCTAssertEqual(source?.fileID.description, "BlackBoxTests/LogFunctionsTests.swift")
        XCTAssertEqual(source?.module, "BlackBoxTests")
        XCTAssertEqual(source?.function.description, "test_logError_source()")
        XCTAssertEqual(source?.line, line)
    }

    func test_logError_outsideOfSpan_hasNoTrace() throws {
        log(error: AnakinKills.maceWindu)
        let event = try XCTUnwrap(spy.errorEvents.first)
        XCTAssertNil(event.trace)
    }

    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    func test_logError_insideSpan_belongsToSpan() throws {
        withSpan("Span") {
            log(error: AnakinKills.maceWindu)
        }
        let span = try XCTUnwrap(spy.startEvents.first?.trace)
        XCTAssertEqual(spy.errorEvents.first?.trace, span)
    }
}
