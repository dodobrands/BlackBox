import BlackBox

final class PrintLogger: BBLoggerProtocol {
    func log(_ event: BlackBox.GenericEvent) {
        printMessage(of: event)
    }

    func log(_ event: BlackBox.ErrorEvent) {
        printMessage(of: event)
    }

    func logStart(_ event: BlackBox.StartEvent) {
        printMessage(of: event)
    }

    func logEnd(_ event: BlackBox.EndEvent) {
        printMessage(of: event)
    }

    private func printMessage(of event: BlackBox.GenericEvent) {
        print(event.message)
    }
}
