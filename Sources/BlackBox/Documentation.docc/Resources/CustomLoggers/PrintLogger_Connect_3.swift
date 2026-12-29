import BlackBox

BlackBox.instance = BlackBox(
    loggers: BlackBox.defaultLoggers + [
        PrintLogger(
            levels: [.warning, .error],
            isEnabled: { remoteFlags.isEnabled("print_logger") }
        )
    ]
)
