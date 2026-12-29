import Foundation
import DBThreadSafe

/// Entry point for logs, errors and measurements
///
/// Static methods create events and pass them to the loggers of ``instance``.
///
/// Loggers are called one after another, on the thread that logs, before the logging call returns.
/// BlackBox has no queue of its own, so a slow logger slows down the code that logs.
///
/// To choose loggers, replace ``instance`` once at app launch. The new instance replaces the default loggers too:
/// use ``defaultLoggers`` to keep them.
/// ```swift
/// BlackBox.instance = BlackBox(
///     loggers: BlackBox.defaultLoggers + [YourLogger()]
/// )
/// ```
/// Events are not stored: a logger never receives what was logged before it was connected.
public class BlackBox {
    /// Instance that holds loggers
    ///
    /// Create instance with desired loggers and replace this one
    public static var instance: BlackBox {
        get { _instance.read() }
        set { _instance.write(newValue) }
    }
    
    nonisolated(unsafe) private static var _instance = DBThreadSafeContainer(BlackBox.default)
    
    private let loggers: [BBLoggerProtocol]
    
    /// Creates ``BlackBox/BlackBox`` instance
    /// - Parameters:
    ///   - loggers: Instances to receive logs from ``BlackBox/BlackBox``
    public init(loggers: [BBLoggerProtocol]) {
        self.loggers = loggers
    }
}

// MARK: - Static
extension BlackBox {
    /// Logs plain message
    /// - Parameters:
    ///   - message: Message to log
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - level: level of log
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    public static func log(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        level: BBLogLevel = .debug,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) {
        BlackBox.current.log(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: level,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs error messages
    /// - Parameters:
    ///   - error: Error to log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    public static func log(
        _ error: Swift.Error,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) {
        BlackBox.current.log(
            error,
            serviceInfo: serviceInfo,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }

    // MARK: - Measurements
    /// Logs measurement start
    /// - Parameters:
    ///   - message: Measurement name
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - level: level of log
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    /// - Returns: Started measurement
    public static func logStart(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        level: BBLogLevel = .debug,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) -> StartEvent {
        BlackBox.current.logStart(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: level,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs measurement start
    /// - Parameter event: measurement start event
    public static func logStart(
        _ event: StartEvent
    ) {
        BlackBox.current.logStart(event)
    }
    
    /// Logs measurement end
    /// - Parameters:
    ///   - event: Measurement start event
    ///   - message: Alternate message to log instead of ``StartEvent`` message.
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    public static func logEnd(
        _ event: StartEvent,
        message: StaticString? = nil,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) {
        BlackBox.current.logEnd(
            event,
            message: message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            category: category,
            outcome: nil,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs measurement end
    /// - Parameter event: measurement end event
    public static func logEnd(
        _ event: EndEvent
    ) {
        BlackBox.current.logEnd(event)
    }

    // MARK: - Level in function name

    /// Logs debug message
    /// - Parameters:
    ///   - message: Message to log
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    public static func debug(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) {
        BlackBox.current.log(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: .debug,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs info message
    /// - Parameters:
    ///   - message: Message to log
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    public static func info(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) {
        BlackBox.current.log(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: .info,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs measurement start with debug level
    /// - Parameters:
    ///   - message: Measurement name
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    /// - Returns: Started measurement
    public static func debugStart(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) -> StartEvent {
        BlackBox.current.logStart(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: .debug,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
    
    /// Logs measurement start with info level
    /// - Parameters:
    ///   - message: Measurement name
    ///   - userInfo: Additional info you'd like to see alongside log
    ///   - serviceInfo: Will be removed in a future version. Don't use it in new code.
    ///   - category: Category of log. E.g. View Lifecycle.
    ///   - parentEvent: Parent log of current log. May be useful for traces.
    ///   - fileID: The fileID where the logs occurs. Contains module name and filename. The default is the fileID of the function where you call log.
    ///   - function: The function where the logs occurs. The default is the function name from where you call log.
    ///   - line: The line where the logs occurs. The default is the line in function from where you call log.
    /// - Returns: Started measurement
    public static func infoStart(
        _ message: StaticString,
        userInfo: BBUserInfo? = nil,
        serviceInfo: BBServiceInfo? = nil,
        category: String? = nil,
        parentEvent: GenericEvent? = nil,
        fileID: StaticString = #fileID,
        function: StaticString = #function,
        line: UInt = #line
    ) -> StartEvent {
        BlackBox.current.logStart(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: .info,
            category: category,
            parentEvent: parentEvent,
            fileID: fileID,
            function: function,
            line: line
        )
    }
}

// MARK: - Instance
extension BlackBox {
    func log(
        _ message: StaticString,
        userInfo: BBUserInfo?,
        serviceInfo: BBServiceInfo?,
        level: BBLogLevel,
        category: String?,
        parentEvent: GenericEvent?,
        fileID: StaticString,
        function: StaticString,
        line: UInt
    ) {
        let source = GenericEvent.Source(
            fileID: fileID,
            function: function,
            line: line
        )
        let event = BlackBox.GenericEvent(
            message.description,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: level,
            category: category,
            parentEvent: parentEvent,
            source: source
        )
        
        loggers.forEach { $0.log(event) }
    }
    
    func log(
        _ error: Error,
        serviceInfo: BBServiceInfo?,
        category: String?,
        parentEvent: GenericEvent?,
        fileID: StaticString,
        function: StaticString,
        line: UInt
    ) {
        let source = GenericEvent.Source(
            fileID: fileID,
            function: function,
            line: line
        )
        let event = BlackBox.ErrorEvent(
            error: error,
            serviceInfo: serviceInfo,
            category: category,
            parentEvent: parentEvent,
            source: source
        )
        
        loggers.forEach { $0.log(event) }
    }
    
    func logStart(
        _ message: StaticString,
        userInfo: BBUserInfo?,
        serviceInfo: BBServiceInfo?,
        level: BBLogLevel,
        category: String?,
        parentEvent: GenericEvent?,
        fileID: StaticString,
        function: StaticString,
        line: UInt
    ) -> BlackBox.StartEvent {
        let source = GenericEvent.Source(
            fileID: fileID,
            function: function,
            line: line
        )
        let event = StartEvent(
            message,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: level,
            category: category,
            parentEvent: parentEvent,
            source: source
        )
        
        logStart(event)
        
        return event
    }
    
    func logStart(
        _ event: BlackBox.StartEvent
    ) {
        loggers.forEach { $0.logStart(event) }
    }
    
    func logEnd(
        _ startEvent: BlackBox.StartEvent,
        message: StaticString?,
        userInfo: BBUserInfo?,
        serviceInfo: BBServiceInfo?,
        category: String?,
        outcome: BlackBox.EndEvent.Outcome?,
        fileID: StaticString,
        function: StaticString,
        line: UInt
    ) {
        let source = GenericEvent.Source(
            fileID: fileID,
            function: function,
            line: line
        )
        let event = EndEvent(
            message: message,
            startEvent: startEvent,
            userInfo: userInfo,
            serviceInfo: serviceInfo,
            level: startEvent.level,
            category: category,
            outcome: outcome,
            source: source
        )
        
        logEnd(event)
    }
    
    func logEnd(
        _ event: BlackBox.EndEvent
    ) {
        loggers.forEach { $0.logEnd(event) }
    }
}

extension BlackBox {
    static var `default`: BlackBox {
        BlackBox(loggers: BlackBox.defaultLoggers)
    }
    
    /// ``OSLogger`` and ``OSSignpostLogger`` with all levels
    public static var defaultLoggers: [BBLoggerProtocol] {
        [
            OSLogger(levels: .allCases),
            OSSignpostLogger(levels: .allCases)
        ]
    }
}
