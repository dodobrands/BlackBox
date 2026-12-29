import Foundation

/// Receives every event from BlackBox
///
/// Conform a type to it to send logs to a destination of your own: see <doc:CustomLoggers_1_Base>.
///
/// Rules for a logger:
/// - **Filter levels yourself.** BlackBox passes every event to every logger.
/// - **Be ready for calls from any thread, including at the same time.** Protect mutable state.
/// - **Return quickly.** The code that logs waits for you. Move slow work to a queue of your own.
/// - **Don't log with BlackBox inside a logger.** The event comes back to the same logger, and the calls never end.
///
/// To show which operation a log belongs to, read ``BlackBox/BlackBox/GenericEvent/trace``: see <doc:Tracing>.
public protocol BBLoggerProtocol {
    /// Logs generic event
    /// - Parameter event: Generic event
    func log(_ event: BlackBox.GenericEvent)
    
    /// Logs error
    /// - Parameter event: Error event
    func log(_ event: BlackBox.ErrorEvent)
    
    // MARK: - Measurements
    /// Logs measurement start
    /// - Parameter event: Measurement start event
    func logStart(_ event: BlackBox.StartEvent)
    
    /// Logs measurement end
    /// - Parameter event: Measurement end event
    func logEnd(_ event: BlackBox.EndEvent)
}
