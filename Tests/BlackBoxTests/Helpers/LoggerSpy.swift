import Foundation
import XCTest
@testable import BlackBox

/// Keeps every received event in delivery order.
///
/// `LoggerMock` remembers only the last event of each kind, which is not enough to check a whole span.
/// Events arrive from several tasks at once, so the storage is guarded by a lock.
final class LoggerSpy: BBLoggerProtocol {
    enum Method: Equatable {
        case log
        case logError
        case logStart
        case logEnd
    }

    struct Call {
        let method: Method
        let event: BlackBox.GenericEvent
    }

    private let lock = NSLock()
    private var storage: [Call] = []

    var calls: [Call] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    var genericEvents: [BlackBox.GenericEvent] {
        calls.filter { $0.method == .log }.map(\.event)
    }

    var errorEvents: [BlackBox.ErrorEvent] {
        calls.filter { $0.method == .logError }.compactMap { $0.event as? BlackBox.ErrorEvent }
    }

    var startEvents: [BlackBox.StartEvent] {
        calls.filter { $0.method == .logStart }.compactMap { $0.event as? BlackBox.StartEvent }
    }

    var endEvents: [BlackBox.EndEvent] {
        calls.filter { $0.method == .logEnd }.compactMap { $0.event as? BlackBox.EndEvent }
    }

    func log(_ event: BlackBox.GenericEvent) {
        record(.log, event)
    }

    func log(_ event: BlackBox.ErrorEvent) {
        record(.logError, event)
    }

    func logStart(_ event: BlackBox.StartEvent) {
        record(.logStart, event)
    }

    func logEnd(_ event: BlackBox.EndEvent) {
        record(.logEnd, event)
    }

    private func record(_ method: Method, _ event: BlackBox.GenericEvent) {
        lock.lock()
        defer { lock.unlock() }
        storage.append(Call(method: method, event: event))
    }
}

/// Sends everything logged through the global instance to a ``LoggerSpy``
class LoggerSpyTestCase: BlackBoxTestCase {
    /// A wait ends as soon as its expectation is fulfilled, so the margin costs nothing and spares slow CI simulators
    let waitTimeout: TimeInterval = 10
    
    var spy: LoggerSpy { logger as! LoggerSpy }

    override func setUp() async throws {
        try await super.setUp()
        let spy = LoggerSpy()
        logger = spy
        BlackBox.instance = .init(loggers: [spy])
    }
}

extension BlackBox.TraceContext {
    /// Context with hand-picked IDs. Real ones are random, which makes failures hard to read.
    static func stub(trace: UInt64, span: UInt64, parent: UInt64? = nil) -> BlackBox.TraceContext {
        BlackBox.TraceContext(
            traceID: BlackBox.TraceID(high: 0, low: trace),
            spanID: BlackBox.SpanID(rawValue: span),
            parentSpanID: parent.map(BlackBox.SpanID.init(rawValue:))
        )
    }
}
