import XCTest
import os
@testable import BlackBox

/// Loggers that know nothing about trace context must see a span as an ordinary measurement
@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
final class SpanInBuiltInLoggersTests: XCTestCase {
    // MARK: - OSLogger

    func test_osLogger_printsStartOfSpanLikeStartOfMeasurement() {
        let logger = RecordingOSLogger(levels: .allCases, logFormat: .fixedLocale)

        let line = #line + 2
        withLoggers([logger]) {
            withSpan("Process") {}
        }

        let expectedResult = """
Start: Process

[Source]
SpanInBuiltInLoggersTests:\(line)
test_osLogger_printsStartOfSpanLikeStartOfMeasurement()
"""
        XCTAssertEqual(logger.messages.first, expectedResult)
    }

    func test_osLogger_printsEndOfSpanLikeEndOfMeasurement() throws {
        let logger = RecordingOSLogger(levels: .allCases, logFormat: .fixedLocale)

        let line = #line + 2
        withLoggers([logger]) {
            withSpan("Process") {}
        }

        XCTAssertEqual(logger.messages.count, 2)
        let message = try XCTUnwrap(logger.messages.last)
        let expectedSuffix = """


[Source]
SpanInBuiltInLoggersTests:\(line)
test_osLogger_printsEndOfSpanLikeEndOfMeasurement()
"""
        XCTAssertTrue(message.hasPrefix("End: Process, duration: "), message)
        XCTAssertTrue(message.hasSuffix(expectedSuffix), message)
    }

    func test_osLogger_skipsSpanOfDisabledLevel() {
        let logger = RecordingOSLogger(levels: [.info, .warning, .error], logFormat: .fixedLocale)

        withLoggers([logger]) {
            withSpan("Process") {}
        }

        XCTAssertTrue(logger.messages.isEmpty, "Span has debug level by default")
    }

    func test_osLogger_printsSpanOfEnabledLevel() {
        let logger = RecordingOSLogger(levels: [.info], logFormat: .fixedLocale)

        withLoggers([logger]) {
            withSpan("Process", level: .info) {}
        }

        XCTAssertEqual(logger.messages.count, 2)
    }

    // MARK: - OSSignpostLogger

    func test_signpostLogger_showsSpanAsInterval() {
        let logger = RecordingSignpostLogger(levels: .allCases)

        withLoggers([logger]) {
            withSpan("Process") {}
        }

        XCTAssertEqual(logger.data.map(\.signpostType), [.begin, .end])
        XCTAssertEqual(logger.data.map(\.message), ["Start: Process", "End: Process"])
    }

    func test_signpostLogger_endsIntervalOfSpanItBegan() throws {
        let logger = RecordingSignpostLogger(levels: .allCases)

        withLoggers([logger]) {
            withSpan("Process", category: "Analytics") {}
        }

        let begin = try XCTUnwrap(logger.data.first)
        let end = try XCTUnwrap(logger.data.last)
        XCTAssertEqual(begin.signpostId.rawValue, end.signpostId.rawValue)
        XCTAssertEqual(begin.name.description, end.name.description)
        XCTAssertEqual(begin.subsystem, end.subsystem)
        XCTAssertEqual([begin.category, end.category], ["Analytics", "Analytics"])
    }

    func test_signpostLogger_showsNestedSpansAsSeparateIntervals() {
        let logger = RecordingSignpostLogger(levels: .allCases)

        withLoggers([logger]) {
            withSpan("Outer") {
                withSpan("Inner") {}
            }
        }

        XCTAssertEqual(logger.data.map(\.signpostType), [.begin, .begin, .end, .end])
        let ids = logger.data.map(\.signpostId.rawValue)
        guard ids.count == 4 else { return }
        XCTAssertEqual(ids[0], ids[3], "Outer interval must be ended by outer span")
        XCTAssertEqual(ids[1], ids[2], "Inner interval must be ended by inner span")
        XCTAssertNotEqual(ids[0], ids[1])
    }

    func test_signpostLogger_endsIntervalOfFailedSpan() {
        let logger = RecordingSignpostLogger(levels: .allCases)

        withLoggers([logger]) {
            try? withSpan("Process") { throw AnakinKills.maceWindu }
        }

        XCTAssertEqual(logger.data.map(\.signpostType), [.begin, .end])
    }
}

/// `OSLoggerMock` keeps only the last message, and a span produces two
private final class RecordingOSLogger: OSLogger {
    private(set) var messages: [String] = []

    override func osLog(_ data: LogData) {
        messages.append(data.message)
    }
}

/// `OSSignpostLoggerMock` keeps only the last signpost, and a span produces two
private final class RecordingSignpostLogger: OSSignpostLogger {
    private(set) var data: [LogData] = []

    override func signpostLog(_ data: LogData) {
        self.data.append(data)
    }
}
