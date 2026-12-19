import Darwin
import Foundation
import IOKit.ps
import os

let log = Logger(subsystem: "com.stanleycocos.lidspan", category: "daemon")

if CommandLine.arguments.dropFirst().elementsEqual(["--status"]) {
    print("power=\(PowerSource.current().rawValue)")
    exit(EXIT_SUCCESS)
}

guard geteuid() == 0, CommandLine.arguments.count == 1 else {
    fputs("Run the background service through LidSpan.\n", stderr)
    exit(EXIT_FAILURE)
}

guard let notifications = IOPSNotificationCreateRunLoopSource({ _ in
    let power = PowerSource.current()
    log.notice("Power source changed: \(power.rawValue, privacy: .public)")
}, nil)?.takeRetainedValue() else {
    log.error("Failed to subscribe to power source notifications")
    exit(EXIT_FAILURE)
}

CFRunLoopAddSource(CFRunLoopGetCurrent(), notifications, .commonModes)
let power = PowerSource.current()
log.notice("Background service started (pid \(getpid()), power \(power.rawValue, privacy: .public))")
CFRunLoopRun()
