import Foundation
import BlackBox

// Code of the Tracing article. It is compiled and tested here to be sure that the article tells the truth.

struct Menu: Sendable {
    let items: [String]
}

// MARK: - Asynchronous operation

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
struct MenuService: Sendable {
    let fetchMenu: @Sendable () async throws -> Menu

    func loadMenu() async throws -> Menu {
        try await withSpan("Load menu", level: .info) {
            log(info: "Loading menu")
            return try await fetchMenu()
        }
    }
}

// MARK: - Synchronous code that starts a task

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
@MainActor
final class PayButton {
    private let checkout: @Sendable () async throws -> Void
    private(set) var checkoutTask: Task<Void, Never>?

    init(checkout: @escaping @Sendable () async throws -> Void) {
        self.checkout = checkout
    }

    func didTap() {
        withSpan("Pay tap") {
            log(info: "Pay tapped")
            checkoutTask = Task {
                // Runs after "Pay tap" has ended and still belongs to it
                do {
                    try await withSpan("Checkout") {
                        try await checkout()
                    }
                } catch {
                    // A cancelled operation is not an error
                    if !(Task.isCancelled || error is CancellationError) {
                        log(error: error)
                    }
                }
            }
        }
    }
}

// MARK: - Errors and cancellation

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
struct CheckoutService: Sendable {
    let checkout: @Sendable () async throws -> Void
    
    func pay() async {
        do {
            try await withSpan("Checkout") {
                try await checkout()
            }
        } catch {
            // A cancelled operation is not an error
            if !(Task.isCancelled || error is CancellationError) {
                log(error: error)
            }
        }
    }
}

// MARK: - Completion handler

protocol Geocoder {
    func address(completion: @escaping @Sendable (String) -> Void)
}

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
struct AddressLoader {
    let geocoder: Geocoder

    func loadAddress(completion: @escaping @Sendable () -> Void) {
        withSpan("Load address") {
            let trace = BlackBox.TraceContext.current
            geocoder.address { address in
                BlackBox.TraceContext.withValue(trace) {
                    log(info: "Address loaded", userInfo: ["address": address])
                }
                completion()
            }
        }
    }
}

// MARK: - New trace

@available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *)
struct PushHandler {
    func handlePush() {
        BlackBox.TraceContext.withValue(nil) {
            withSpan("Handle push") {
                log(info: "Push received")
            }
        }
    }
}

// MARK: - Traceparent header

func addTraceparent(to request: inout URLRequest) {
    guard let trace = BlackBox.TraceContext.current else { return }
    request.setValue("00-\(trace.traceID)-\(trace.spanID)-01", forHTTPHeaderField: "traceparent")
}

// MARK: - Name conflict

struct OrderTracker {
    func trackOrder() {
        let log = BlackBox.debugStart("Track order")
        // `log(info:)` can't be called here by its bare name: the local constant hides it
#if compiler(>=6.3)
        BlackBox::log(info: "Tracking order")
#else
        BlackBox.info("Tracking order")
#endif
        BlackBox.info("Order tracked")
        BlackBox.logEnd(log)
    }
}

// MARK: - Availability check

final class MenuParser {
    private(set) var parsedMenus = 0
    
    func parse() {
        if #available(iOS 13, macOS 10.15, tvOS 13, watchOS 6, *) {
            withSpan("Parse menu") {
                parseMenu()
            }
        } else {
            parseMenu()
        }
    }
    
    private func parseMenu() {
        parsedMenus += 1
    }
}
