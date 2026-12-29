import Foundation

/// Appends logs to a text file
///
/// By default the file is `BlackBox_FSLogger` in the Documents directory. Its location is in ``fullpath``.
///
/// The file is written on a queue, so the last logs before a crash may be missing.
/// Pass `nil` as `queue` to write on the thread that logs. Write errors are ignored.
///
/// > Warning: The file grows without a limit. ``FSLogger`` never trims or rotates it.
public class FSLogger: BBLoggerProtocol {
    /// Full path to log file
    public let fullpath: URL
    private let levels: [BBLogLevel]
    private let queue: DispatchQueue?
    private let logFormat: BBLogFormat
    
    /// Creates FS logger
    /// - Parameters:
    ///   - path: path to directory where log file will be stored
    ///   - name: filename
    ///   - levels: levels to log
    ///   - queue: Queue to write the file on. `nil` writes on the thread that logs.
    ///   - logFormat: Format of [`userInfo`](doc:BlackBox/BlackBox/GenericEvent/userInfo), level icons and durations
    public init(
        path: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!,
        name: String = "BlackBox_FSLogger",
        levels: [BBLogLevel],
        queue: DispatchQueue? = DispatchQueue(label: String(describing: FSLogger.self)),
        logFormat: BBLogFormat = BBLogFormat()
    ) throws {
        self.fullpath = path.appendingPathComponent(name)
        self.levels = levels
        self.queue = queue
        self.logFormat = logFormat
        
        try createDirectory(at: path)
    }
    
    private func createDirectory(at path: URL) throws {
        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: path.path) else { return }
        try fileManager.createDirectory(at: path, withIntermediateDirectories: true, attributes: nil)
    }
    
    public func log(_ event: BlackBox.GenericEvent) {
        fsLog(event)
    }
    
    public func log(_ event: BlackBox.ErrorEvent) {
        fsLog(event)
    }
    
    public func logStart(_ event: BlackBox.StartEvent) {
        fsLog(event)
    }
    
    public func logEnd(_ event: BlackBox.EndEvent) {
        fsLog(event)
    }
}

extension FSLogger {
    
    private func fsLog(_ event: BlackBox.GenericEvent) {
        guard levels.contains(event.level) else { return }
        
        let userInfo = event.userInfo?.bbLogDescription(with: logFormat.userInfoFormatOptions) ?? "nil"
        
        let icon = logFormat.icon(for: event.level)
        let timestamp = String(describing: event.timestamp)
        let title = [icon, timestamp]
            .compactMap { $0 }
            .joined(separator: " ")
        
        let subtitle = event.source.filename + ", " + event.source.function.description
        
        let content = event.messageWithFormattedDuration(using: logFormat.measurementFormatter)
        
        let footer = "[User Info]:" + "\n" + userInfo
        
        let messageToLog = title + "\n" + subtitle + "\n\n" + content + "\n\n" + footer + "\n\n\n"
        
        log(messageToLog, fullpath: fullpath)
    }
    
    private func log(_ string: String, fullpath: URL) {
        let work: @Sendable () -> () = {
            if let handle = try? FileHandle(forWritingTo: fullpath) {
                defer { handle.closeFile() }
                guard let data = string.data(using: .utf8) else { return }
                
                handle.seekToEndOfFile()
                handle.write(data)
            } else {
                try? string.write(to: fullpath, atomically: true, encoding: .utf8)
            }
        }
        
        if let queue {
            queue.async { [work] in
                work()
            }
        } else {
            work()
        }
    }
}
