import Foundation
import BlackBox

/// Logger from the Tracing article: prints trace context next to each message
final class TraceLogger: BBLoggerProtocol {
    private let output: (String) -> Void

    init(output: @escaping (String) -> Void) {
        self.output = output
    }

    func log(_ event: BlackBox.GenericEvent) {
        output(line(for: event))
    }

    func log(_ event: BlackBox.ErrorEvent) {
        output(line(for: event))
    }

    func logStart(_ event: BlackBox.StartEvent) {
        output(line(for: event))
    }

    func logEnd(_ event: BlackBox.EndEvent) {
        output(line(for: event) + " " + status(of: event))
    }

    private func line(for event: BlackBox.GenericEvent) -> String {
        guard let trace = event.trace else { return event.message }

        var line = "\(event.message) trace=\(trace.traceID) span=\(trace.spanID)"
        if let parentSpanID = trace.parentSpanID {
            line += " parent=\(parentSpanID)"
        }
        return line
    }

    private func status(of event: BlackBox.EndEvent) -> String {
        switch event.outcome {
        case .success:
            return "succeeded"
        case .failure:
            return "failed"
        case .cancellation:
            return "cancelled"
        case nil:
            // Measurement was ended with logEnd, which doesn't know how the operation finished
            return "ended"
        }
    }
}
