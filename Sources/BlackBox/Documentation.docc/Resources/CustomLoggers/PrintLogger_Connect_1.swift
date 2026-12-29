import BlackBox

BlackBox.instance = BlackBox(
    loggers: BlackBox.defaultLoggers + [PrintLogger()]
)
