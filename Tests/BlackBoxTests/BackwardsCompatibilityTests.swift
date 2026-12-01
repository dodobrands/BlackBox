//
//  PublicApiTests.swift
//  
//
//  Created by Aleksey Berezka on 21.12.2023.
//

import Foundation
import XCTest
import BlackBox

/// 
/// Anything that's public should be included in this test. Simple call is enough.
/// 
/// If you're marking something already existing as public — add it here.
/// If you're adding something new and it's public — add it here.
/// 
/// If you're testing methods — make sure to include all possible arguments
/// For optional argument provide nil, so that it won't become required without notice
/// For collections provide any value that's suitable, so that test will fail if expected type changes 
/// 
/// If you're testing data — make sure to include all possible constants/variables of a struct/class/etc
/// Check that variables are modifiable — so that test will fail if it's converted to constant
/// 
/// If any of this tests won't compile — you've broke backwards compatibility.
/// There are two options:
///     1. Restore backwards compatibility, so that api call remains the same
///     2. Go forward, but make sure this changes are released to public in a major release, not minor or patch.
///     

class PublicApiTests: XCTestCase {
    enum Error: Swift.Error, BBLogLevelProvider {
        case someError
        
        var level: BBLogLevel { .debug }
    }
    
    func test_BlackBox() {
        let defaultLoggers = BlackBox.defaultLoggers
        let instance = BlackBox(loggers: defaultLoggers)
        BlackBox.instance = instance
        
        BlackBox.log(
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        BlackBox.log(
            Error.someError,
            serviceInfo: nil,
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let startEvent = BlackBox.logStart(
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        BlackBox.logStart(startEvent)
        
        BlackBox.logEnd(
            startEvent,
            message: nil,
            userInfo: nil,
            serviceInfo: nil,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        BlackBox.debug("Message")
        BlackBox.info("Message")
        
        let startEventDebug = BlackBox.debugStart("Message")
        BlackBox.logEnd(startEventDebug)
        
        let startEventInfo = BlackBox.infoStart("Message")
        BlackBox.logEnd(startEventInfo)
    }
    
    func test_events() {
        let source = BlackBox.GenericEvent.Source(
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let _ = source.fileID
        let _ = source.module
        let _ = source.filename
        let _ = source.function
        let _ = source.line
        
        let genericEvent = BlackBox.GenericEvent(
            id: UUID(), 
            timestamp: Date(),
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            source: source
        )
        
        let _ = genericEvent.id
        let _ = genericEvent.timestamp
        let _ = genericEvent.message
        let _ = genericEvent.userInfo
        let _ = genericEvent.serviceInfo
        let _ = genericEvent.level
        let _ = genericEvent.category
        let _ = genericEvent.parentEvent
        let _ = genericEvent.source
        let _ = genericEvent.formattedDuration(using: MeasurementFormatter())
        let _ = genericEvent.messageWithFormattedDuration(using: MeasurementFormatter())
        let _ = genericEvent.isTrace
        
        let _ = BlackBox.GenericEvent(
            id: UUID(), 
            timestamp: Date(),
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let errorEvent = BlackBox.ErrorEvent(
            id: UUID(), 
            timestamp: Date(),
            error: Error.someError, 
            serviceInfo: nil, 
            category: nil,
            parentEvent: nil,
            source: source
        )
        let _ = errorEvent.error
        
        let _ = BlackBox.ErrorEvent(
            id: UUID(), 
            timestamp: Date(),
            error: Error.someError, 
            serviceInfo: nil, 
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let startEvent = BlackBox.StartEvent(
            id: UUID(),
            timestamp: Date(),
            "Message", 
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            source: source
        )
        let _ = startEvent.rawMessage
        
        let _ = BlackBox.StartEvent(
            id: UUID(),
            timestamp: Date(),
            "Message", 
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let endEvent = BlackBox.EndEvent(
            id: UUID(), 
            timestamp: Date(), 
            message: nil, 
            startEvent: startEvent, 
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil, 
            source: source
        )
        let _ = endEvent.rawMessage
        let _ = endEvent.startEvent
        let _ = endEvent.duration
        
        let _ = BlackBox.EndEvent(
            id: UUID(), 
            timestamp: Date(), 
            message: nil, 
            startEvent: startEvent, 
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
    }
    
    func test_levels() {
        let _ = BBLogLevel.debug
        let _ = BBLogLevel.info
        let _ = BBLogLevel.warning
        let _ = BBLogLevel.error
        let _ = BBLogLevel.allCases
        let _:[BBLogLevel] = .allCases
    }
    
    
    
    func test_levelsIcons() {
        // support optional values
        _ = BBLogFormat.Icons(
            debug: nil,
            info: nil,
            warning: nil,
            error: nil
        )
        
        // values are strings
        let icons = BBLogFormat.Icons(
            debug: "❤️",
            info: "❤️",
            warning: "❤️",
            error: "❤️"
        )
        
        let format = BBLogFormat(levelsIcons: icons)
        _ = format.icon(for: .debug)
    }
    
    func test_loggerProtocol() {
        struct Logger: BBLoggerProtocol {
            func log(_ event: BlackBox.GenericEvent) {}
            func log(_ event: BlackBox.ErrorEvent) { }
            func logStart(_ event: BlackBox.StartEvent) { }
            func logEnd(_ event: BlackBox.EndEvent) { }
        }
    }
    
    func test_osLogger() {
        let logger = OSLogger(
            levels: [.debug],
            logFormat: BBLogFormat()
        )
        
        let genericEvent = BlackBox.GenericEvent("Message")
        let errorEvent = BlackBox.ErrorEvent(error: Error.someError)
        let startEvent = BlackBox.StartEvent("Message")
        let endEvent: BlackBox.EndEvent = BlackBox.EndEvent(startEvent: startEvent)
        
        logger.log(genericEvent)
        logger.log(errorEvent)
        logger.logStart(startEvent)
        logger.logEnd(endEvent)
    }
    
    func test_osSignpostLogger() {
        let logger = OSSignpostLogger(levels: [.debug])
        
        let genericEvent = BlackBox.GenericEvent("Message")
        let errorEvent = BlackBox.ErrorEvent(error: Error.someError)
        let startEvent = BlackBox.StartEvent("Message")
        let endEvent: BlackBox.EndEvent = BlackBox.EndEvent(startEvent: startEvent)
        
        logger.log(genericEvent)
        logger.log(errorEvent)
        logger.logStart(startEvent)
        logger.logEnd(endEvent)
    }
    
    func test_fsLogger() throws {
        let logger = try FSLogger(
            path: URL(fileURLWithPath: "~/Caches"),
            name: "FSLogger",
            levels: [.debug],
            queue: .global(),
            logFormat: BBLogFormat()
        )
        
        let genericEvent = BlackBox.GenericEvent("Message")
        let errorEvent = BlackBox.ErrorEvent(error: Error.someError)
        let startEvent = BlackBox.StartEvent("Message")
        let endEvent: BlackBox.EndEvent = BlackBox.EndEvent(startEvent: startEvent)
        
        logger.log(genericEvent)
        logger.log(errorEvent)
        logger.logStart(startEvent)
        logger.logEnd(endEvent)
    }
    
    func test_traceContext() {
        let context: BlackBox.TraceContext? = BlackBox.TraceContext.current
        
        let _: BlackBox.TraceID? = context?.traceID
        let _: BlackBox.SpanID? = context?.spanID
        let _: BlackBox.SpanID? = context?.parentSpanID
        let _: String? = context?.traceID.description
        let _: String? = context?.spanID.description
        
        func isSendableAndHashable<T: Sendable & Hashable>(_ type: T.Type) {}
        isSendableAndHashable(BlackBox.TraceContext.self)
        isSendableAndHashable(BlackBox.TraceID.self)
        isSendableAndHashable(BlackBox.SpanID.self)
        
        func isCustomStringConvertible<T: CustomStringConvertible>(_ type: T.Type) {}
        isCustomStringConvertible(BlackBox.TraceID.self)
        isCustomStringConvertible(BlackBox.SpanID.self)
    }
    
    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    func test_traceContext_withValue() async throws {
        let context: BlackBox.TraceContext? = nil
        
        let _: Int = BlackBox.TraceContext.withValue(context) { 1 }
        let _: Int = try BlackBox.TraceContext.withValue(context) { () throws -> Int in 1 }
        BlackBox.TraceContext.withValue(context) { 1 }
        
        let _: Int = await BlackBox.TraceContext.withValue(context) {
            await Task.yield()
            return 1
        }
        let _: Int = try await BlackBox.TraceContext.withValue(context) { () async throws -> Int in
            await Task.yield()
            return 1
        }
    }
    
    func test_events_traceAndOutcome() {
        let source = BlackBox.GenericEvent.Source(
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let genericEvent = BlackBox.GenericEvent(
            id: UUID(),
            timestamp: Date(),
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            trace: nil,
            source: source
        )
        let _: BlackBox.TraceContext? = genericEvent.trace
        
        let _ = BlackBox.GenericEvent(
            id: UUID(),
            timestamp: Date(),
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            parentEvent: nil,
            trace: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let _ = BlackBox.ErrorEvent(
            id: UUID(),
            timestamp: Date(),
            error: Error.someError,
            serviceInfo: nil,
            category: nil,
            parentEvent: nil,
            trace: nil,
            source: source
        )
        
        let _ = BlackBox.ErrorEvent(
            id: UUID(),
            timestamp: Date(),
            error: Error.someError,
            serviceInfo: nil,
            category: nil,
            parentEvent: nil,
            trace: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        let startEvent = BlackBox.StartEvent("Message")
        let _: BlackBox.TraceContext? = startEvent.trace
        
        let endEvent = BlackBox.EndEvent(
            id: UUID(),
            timestamp: Date(),
            message: nil,
            startEvent: startEvent,
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            outcome: nil,
            source: source
        )
        let _: BlackBox.TraceContext? = endEvent.trace
        let outcome: BlackBox.EndEvent.Outcome? = endEvent.outcome
        
        let _ = BlackBox.EndEvent(
            id: UUID(),
            timestamp: Date(),
            message: nil,
            startEvent: startEvent,
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            outcome: BlackBox.EndEvent.Outcome.success,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        
        // Exhaustive on purpose: a new case must break this test, as it breaks loggers
        switch outcome {
        case .success:
            break
        case .failure(let error):
            let _: any Swift.Error = error
        case .cancellation(let error):
            let _: any Swift.Error = error
        case nil:
            break
        }
        
        let _ = BlackBox.EndEvent.Outcome.failure(Error.someError)
        let _ = BlackBox.EndEvent.Outcome.cancellation(Error.someError)
        
        func isSendable<T: Sendable>(_ type: T.Type) {}
        isSendable(BlackBox.EndEvent.Outcome.self)
    }
    
    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    func test_withSpan() async throws {
        let _: Int = withSpan(
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        ) {
            1
        }
        
        let _: Int = try withSpan("Message") { () throws -> Int in 1 }
        withSpan("Message") { 1 }
        
        let _: Int = await withSpan(
            "Message",
            userInfo: nil,
            serviceInfo: nil,
            level: .debug,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        ) {
            await Task.yield()
            return 1
        }
        
        let _: Int = try await withSpan("Message") { () async throws -> Int in
            await Task.yield()
            return 1
        }
    }
    
    func test_logFunctions() {
        log(
            info: "Message",
            userInfo: nil,
            serviceInfo: nil,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        log(info: "Message")
        
        log(
            error: Error.someError,
            serviceInfo: nil,
            category: nil,
            fileID: #fileID,
            function: #function,
            line: #line
        )
        log(error: Error.someError)
    }
    
    @available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
    func test_withLoggers() async throws {
        let loggers: [BBLoggerProtocol] = BlackBox.defaultLoggers
        
        let _: Int = withLoggers(loggers) { 1 }
        let _: Int = try withLoggers(loggers) { () throws -> Int in 1 }
        withLoggers(loggers) { 1 }
        
        let _: Int = await withLoggers(loggers) {
            await Task.yield()
            return 1
        }
        let _: Int = try await withLoggers(loggers) { () async throws -> Int in
            await Task.yield()
            return 1
        }
    }
    
    func test_format() {
        let format = BBLogFormat(
            userInfoFormatOptions: [.fragmentsAllowed],
            sourceSectionInline: false,
            levelsIcons: .withDefaultIcons,
            measurementFormatter: MeasurementFormatter(),
            addEmptyLinePrefix: false
        )
        
        let _ = format.userInfoFormatOptions
        let _ = format.sourceSectionInline
        let _ = format.levelsIcons
        let _ = format.measurementFormatter
        let _ = format.addEmptyLinePrefix
    }
}
