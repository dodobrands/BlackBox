import BlackBox
import Foundation

// Code of the README, the landing page, the Logging Errors article and the tutorial.
// It is compiled here to notice when an API change breaks them. Keep the texts and this file in step.

// MARK: - README and landing page

enum MenuError: Error {
    case emptyCategory
}

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
struct ReadmeExamples {
    let fetchMenu: () async throws -> Menu

    func logs(attempt: Int, error: any Error) {
        BlackBox.info("Menu opened", userInfo: ["city": "Dubai"], category: "Menu")
        BlackBox.debug("Logged in", userInfo: ["attempt": attempt])
        BlackBox.log("Menu is outdated", level: .warning)
        BlackBox.log(error)
        BlackBox.log(MenuError.emptyCategory)
    }

    func measurement() async throws -> Menu {
        let menu = try await withSpan("Load menu") {
            BlackBox.debug("Requesting menu")
            return try await fetchMenu()
        }
        return menu
    }

    func chooseLevels() {
        BlackBox.instance = BlackBox(
            loggers: [
                OSLogger(levels: [.warning, .error])
            ]
        )
    }

    func connect(isEnabled: @escaping @Sendable () -> Bool) {
        BlackBox.instance = BlackBox(
            loggers: BlackBox.defaultLoggers + [
                PrintLogger(levels: [.warning, .error], isEnabled: isEnabled)
            ]
        )
    }
}

// MARK: - Logging Errors

enum ParsingError: Error {
    case unknownCategory(rawValue: Int)
}

extension ParsingError: CustomNSError {
    var errorCode: Int {
        switch self {
        case .unknownCategory: return 0
        }
    }

    var errorUserInfo: [String: Any] {
        switch self {
        case .unknownCategory(let rawValue): return ["rawValue": rawValue]
        }
    }
}

extension ParsingError: BBLogMessageProvider {
    var logMessage: String {
        switch self {
        case .unknownCategory: return "Unknown category in menu"
        }
    }
}

extension ParsingError: BBLogLevelProvider {
    var level: BBLogLevel {
        switch self {
        case .unknownCategory(let rawValue):
            // Category 2 is retired but still present in old orders
            return rawValue == 2 ? .warning : .error
        }
    }
}

private enum PrivateParsingError: Error {
    case unknownCategory
}

extension PrivateParsingError: CustomNSError {
    static var errorDomain: String { "ParsingError" }
}
