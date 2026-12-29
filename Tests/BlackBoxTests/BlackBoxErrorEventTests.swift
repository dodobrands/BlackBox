//
//  BlackBoxErrorEventTests.swift
//  
//
//  Created by Aleksey Berezka on 13.10.2022.
//

import XCTest
@testable import BlackBox
@testable import ExampleModule

class BlackBoxErrorEventTests: BlackBoxTestCase {
    func test_error() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.error as? AnakinKills, AnakinKills.maceWindu)
    }
    
    func test_message() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.message, "AnakinKills.maceWindu")
    }
    
    func test_message_fromAnotherModule() {
        ExampleService().logSomeError()
        XCTAssertEqual(testableLogger.errorEvent?.message, "ExampleError.taskFailed")
    }
    
    func test_message_hasNoWithAssociatedValue() {
        BlackBox.log(AnakinKills.younglings(count: 11))
        XCTAssertEqual(testableLogger.errorEvent?.message, "AnakinKills.younglings")
    }
    
    func test_userInfo_hasAssociatedValue() {
        BlackBox.log(AnakinKills.younglings(count: 11))
        XCTAssertEqual(testableLogger.errorEvent?.userInfo as? [String: Int], ["count": 11])
    }
    
    func test_serviceInfo() {
        BlackBox.log(AnakinKills.maceWindu, serviceInfo: Lightsaber(color: "purple"))
        XCTAssertEqual(testableLogger.errorEvent?.serviceInfo as? Lightsaber, Lightsaber(color: "purple"))
    }
    
    func test_defaultLevel() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.level, .error)
    }
    
    func test_category() {
        BlackBox.log(AnakinKills.maceWindu, category: "Analytics")
        XCTAssertEqual(testableLogger.errorEvent?.category, "Analytics")
    }
    
    func test_parentEvent() {
        let parentEvent = BlackBox.GenericEvent("Test")
        BlackBox.log(AnakinKills.maceWindu, parentEvent: parentEvent)
        XCTAssertEqual(testableLogger.errorEvent?.parentEvent, parentEvent)
    }
    
    func test_fileID() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.source.fileID.description, "BlackBoxTests/BlackBoxErrorEventTests.swift")
    }
    
    func test_module() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.source.module, "BlackBoxTests")
    }
    
    func test_filename() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.source.filename, "BlackBoxErrorEventTests")
    }
    
    func test_function() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.source.function.description, "test_function()")
    }
    
    func test_line() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.source.line, 80)
    }
    
    func test_durationFormattedIsNil() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertNil(testableLogger.errorEvent?.formattedDuration(using: MeasurementFormatter()))
    }
    
    func test_messageWithDurationFormattedIsMessageItself() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.message, testableLogger.errorEvent?.messageWithFormattedDuration(using: MeasurementFormatter()))
    }
    
    func test_isTrace() {
        BlackBox.log(AnakinKills.maceWindu)
        XCTAssertEqual(testableLogger.errorEvent?.isTrace, false)
    }
    
    func test_message_fromMessageProvider() {
        BlackBox.log(CustomMessageError.fetchFailed)
        XCTAssertEqual(testableLogger.errorEvent?.message, "Fetch failed")
    }
    
    // MARK: - Private and local types
    
    func test_message_ofPrivateError_hasNoMemoryAddress() {
        BlackBox.log(MenuError.emptyCategory)
        XCTAssertEqual(testableLogger.errorEvent?.message, "MenuError.emptyCategory")
    }
    
    func test_message_ofPrivateErrorNestedInAnotherType_hasNoMemoryAddress() {
        BlackBox.log(Outer.privateError)
        XCTAssertEqual(testableLogger.errorEvent?.message, "Outer.N.raw")
    }
    
    func test_message_ofLocalError_hasNoMemoryAddress() {
        enum LocalError: Error {
            case failed
        }
        BlackBox.log(LocalError.failed)
        XCTAssertEqual(testableLogger.errorEvent?.message, "BlackBoxErrorEventTests.LocalError.failed")
    }
    
    func test_message_ofErrorWithPrivateGenericArgument_hasNoMemoryAddress() {
        BlackBox.log(Box<PrivateValue>.BoxError.empty)
        XCTAssertEqual(testableLogger.errorEvent?.message, "Box<BlackBoxTests.PrivateValue>.BoxError.empty")
    }
    
    func test_message_ofPrivateClass_isTheSameAsOfInternalClass() {
        BlackBox.log(InternalClassError())
        XCTAssertEqual(testableLogger.errorEvent?.message, "InternalClassError.BlackBoxTests.InternalClassError")
        BlackBox.log(PrivateClassError())
        XCTAssertEqual(testableLogger.errorEvent?.message, "PrivateClassError.BlackBoxTests.PrivateClassError")
    }
    
    func test_message_ofStruct() {
        BlackBox.log(StructError(id: 1))
        XCTAssertEqual(testableLogger.errorEvent?.message, "StructError.StructError")
    }
    
    func test_message_ofCustomNSError_hasItsDomain() {
        BlackBox.log(CustomDomainError.failed(id: 1))
        XCTAssertEqual(testableLogger.errorEvent?.message, "Menu.failed")
    }
    
    func test_message_keepsDomainThatOnlyStartsWithModuleName() {
        BlackBox.log(SimilarDomainError.failed)
        XCTAssertEqual(testableLogger.errorEvent?.message, "BlackBoxTestsKit.Menu.failed")
    }
    
    func test_message_keepsDomainEqualToModuleName() {
        BlackBox.log(ModuleDomainError.failed)
        XCTAssertEqual(testableLogger.errorEvent?.message, "BlackBoxTests.failed")
    }
    
    func test_message_ofSwiftErrorBridgedToNSErrorAndBack() {
        BlackBox.log((AnakinKills.maceWindu as NSError) as Error)
        XCTAssertEqual(testableLogger.errorEvent?.message, "AnakinKills.maceWindu")
    }
    
    // MARK: - System errors
    
    func test_message_ofURLError() {
        let error = URLError(.cancelled)
        BlackBox.log(error)
        XCTAssertEqual(testableLogger.errorEvent?.message, "NSURLErrorDomain -999: \(error.localizedDescription)")
    }
    
    func test_message_ofCocoaError() {
        let error = CocoaError(.fileNoSuchFile)
        BlackBox.log(error)
        XCTAssertEqual(testableLogger.errorEvent?.message, "NSCocoaErrorDomain 4: \(error.localizedDescription)")
    }
    
    func test_message_ofPOSIXError() {
        let error = POSIXError(.ENOENT)
        BlackBox.log(error)
        XCTAssertEqual(testableLogger.errorEvent?.message, "NSPOSIXErrorDomain 2: \(error.localizedDescription)")
    }
    
    /// Fails only in optimized builds: there the cast keeps `URLError` as is instead of taking `NSError` out of it
    func test_message_ofSystemErrorCastFromGenericValue() throws {
        let urlError = URLError(.cancelled)
        BlackBox.log(try XCTUnwrap(castToError(urlError)))
        XCTAssertEqual(testableLogger.errorEvent?.message, "NSURLErrorDomain -999: \(urlError.localizedDescription)")
        
        let cocoaError = CocoaError(.fileNoSuchFile)
        BlackBox.log(try XCTUnwrap(castToError(cocoaError)))
        XCTAssertEqual(testableLogger.errorEvent?.message, "NSCocoaErrorDomain 4: \(cocoaError.localizedDescription)")
        
        BlackBox.log(try XCTUnwrap(castToError(MenuError.emptyCategory)))
        XCTAssertEqual(testableLogger.errorEvent?.message, "MenuError.emptyCategory")
    }
    
    func test_message_ofNSErrorWithDomainOfPrivateError_hasNoMemoryAddress() {
        let domain = (MenuError.emptyCategory as NSError).domain
        BlackBox.log(NSError(domain: domain, code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed in \(domain)"]))
        XCTAssertEqual(testableLogger.errorEvent?.message, "BlackBoxTests.MenuError 0: Failed in BlackBoxTests.MenuError")
    }
    
    func test_message_ofNSError_hasFullDomainAndText() {
        BlackBox.log(NSError(domain: "BlackBoxTests.Network", code: 7, userInfo: [NSLocalizedDescriptionKey: "Can't connect (offline)"]))
        XCTAssertEqual(testableLogger.errorEvent?.message, "BlackBoxTests.Network 7: Can't connect (offline)")
    }
    
    func test_message_ofNSErrorSubclass() {
        BlackBox.log(NSErrorSubclass(domain: "Network", code: 7, userInfo: [NSLocalizedDescriptionKey: "No connection"]))
        XCTAssertEqual(testableLogger.errorEvent?.message, "Network 7: No connection")
    }
    
    func test_message_ofNSErrorSubclass_fromMessageProvider() {
        BlackBox.log(NSErrorWithMessage(domain: "Network", code: 7))
        XCTAssertEqual(testableLogger.errorEvent?.message, "Custom message")
    }
}

private func castToError<Value>(_ value: Value) -> Error? {
    value as? Error
}

private enum MenuError: Error {
    case emptyCategory
}

enum Outer {
    static let privateError: Error = N.raw(3)
    
    private enum N: Error {
        case raw(Int)
    }
}

private struct PrivateValue {}

enum Box<Value> {
    enum BoxError: Error {
        case empty
    }
}

final class InternalClassError: Error {}

private final class PrivateClassError: Error {}

struct StructError: Error {
    let id: Int
}

private enum CustomDomainError: CustomNSError {
    case failed(id: Int)
    
    static var errorDomain: String { "Menu" }
}

private enum SimilarDomainError: CustomNSError {
    case failed
    
    static var errorDomain: String { "BlackBoxTestsKit.Menu" }
}

private enum ModuleDomainError: CustomNSError {
    case failed
    
    static var errorDomain: String { "BlackBoxTests" }
}

private class NSErrorSubclass: NSError, @unchecked Sendable {}

private final class NSErrorWithMessage: NSError, BBLogMessageProvider, @unchecked Sendable {
    var logMessage: String { "Custom message" }
}

private enum CustomMessageError: Error, BBLogMessageProvider {
    case fetchFailed
    
    var logMessage: String { "Fetch failed" }
}
