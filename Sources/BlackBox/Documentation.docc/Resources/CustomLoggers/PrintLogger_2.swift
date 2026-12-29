import BlackBox

final class PrintLogger: BBLoggerProtocol {
    private let levels: [BBLogLevel]

    init(levels: [BBLogLevel]) {
        self.levels = levels
    }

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
        guard levels.contains(event.level) else { return }
        print(event.message)
    }
}
