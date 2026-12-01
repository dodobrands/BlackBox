import Foundation

/// Logs info message
///
/// Inside of a span the message is linked to that span.
/// - Parameters:
///   - message: Message to log
///   - userInfo: Additional info you'd like to see alongside log
///   - serviceInfo: to be deleted
///   - category: Category of log. E.g. View Lifecycle.
///   - fileID: The fileID where the logs occurs. Containts module name and filename. The default is the fileID of the function where you call log.
///   - function: The function where the logs occurs. The default is the function name from where you call log.
///   - line: The line where the logs occurs. The default is the line in function from where you call log.
public func log(
    info message: StaticString,
    userInfo: BBUserInfo? = nil,
    serviceInfo: BBServiceInfo? = nil,
    category: String? = nil,
    fileID: StaticString = #fileID,
    function: StaticString = #function,
    line: UInt = #line
) {
    BlackBox.instance.log(
        message,
        userInfo: userInfo,
        serviceInfo: serviceInfo,
        level: .info,
        category: category,
        parentEvent: nil,
        fileID: fileID,
        function: function,
        line: line
    )
}

/// Logs error
///
/// Inside of a span the error is linked to that span.
/// - Parameters:
///   - error: Error to log
///   - serviceInfo: to be deleted
///   - category: Category of log. E.g. View Lifecycle.
///   - fileID: The fileID where the logs occurs. Containts module name and filename. The default is the fileID of the function where you call log.
///   - function: The function where the logs occurs. The default is the function name from where you call log.
///   - line: The line where the logs occurs. The default is the line in function from where you call log.
public func log(
    error: Swift.Error,
    serviceInfo: BBServiceInfo? = nil,
    category: String? = nil,
    fileID: StaticString = #fileID,
    function: StaticString = #function,
    line: UInt = #line
) {
    BlackBox.instance.log(
        error,
        serviceInfo: serviceInfo,
        category: category,
        parentEvent: nil,
        fileID: fileID,
        function: function,
        line: line
    )
}
