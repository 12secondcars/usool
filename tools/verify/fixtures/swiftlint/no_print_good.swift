import os

let logger = Logger(subsystem: "app.usool.ios", category: "progress")

// Never print(value): it reaches the device console.
func logProgress(_ value: Int) {
    logger.debug("progress \(value)")
}

let hint = "print(is fine inside a string)"
