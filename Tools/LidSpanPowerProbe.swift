import Darwin
import Foundation
import IOKit
import IOKit.ps
import IOKit.pwr_mgt

@main
struct LidSpanPowerProbe {
    static func main() {
        guard CommandLine.arguments.count == 1, geteuid() == 0 else {
            fputs("Run this local validation tool as an administrator.\n", stderr)
            exit(EXIT_FAILURE)
        }

        let probe = PowerProbe()
        guard PowerSource.current() == .adapter, probe.sleepDisabled() == false else {
            fputs("Connect AC power and verify that SleepDisabled is 0 before starting.\n", stderr)
            exit(EXIT_FAILURE)
        }
        guard let notifications = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerProbe>.fromOpaque(context).takeUnretainedValue().checkPower()
        }, Unmanaged.passUnretained(probe).toOpaque())?.takeRetainedValue() else {
            fputs("Could not subscribe to power-source notifications.\n", stderr)
            exit(EXIT_FAILURE)
        }

        let signals = [SIGINT, SIGTERM, SIGHUP].map { number in
            signal(number, SIG_IGN)
            let handler = DispatchSource.makeSignalSource(signal: number, queue: .main)
            handler.setEventHandler { _ = probe.finish(reason: "Interrupted") }
            handler.resume()
            return handler
        }
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + .seconds(1), repeating: .seconds(1))
        timer.setEventHandler { probe.checkPower() }
        timer.resume()

        CFRunLoopAddSource(CFRunLoopGetMain(), notifications, .commonModes)
        if probe.apply() {
            withExtendedLifetime((signals, timer)) { CFRunLoopRun() }
        }
        exit(probe.succeeded ? EXIT_SUCCESS : EXIT_FAILURE)
    }
}

private final class PowerProbe {
    private let deadline = DispatchTime.now() + .seconds(180)
    private(set) var succeeded = false
    private var endingReason: String?
    private var applied = false

    func apply() -> Bool {
        guard PowerSource.current() == .adapter, sleepDisabled() == false else {
            report("Power or sleep settings changed before the test started.")
            return false
        }
        guard runPmset(["-a", "disablesleep", "1"]) != nil, sleepDisabled() == true else {
            return !finish(reason: "Could not verify that the sleep setting was applied")
        }
        applied = true
        report("SleepDisabled=1. Close the lid on AC and disconnect AC while it is closed. Limit: 3 minutes.")
        return true
    }

    func checkPower() {
        if let endingReason {
            finish(reason: endingReason)
            return
        }
        let power = PowerSource.current()
        if power != .adapter {
            finish(reason: "Power changed to \(power.rawValue)")
        } else if DispatchTime.now() >= deadline {
            finish(reason: "Time limit reached")
        }
    }

    @discardableResult
    func finish(reason: String) -> Bool {
        endingReason = reason
        guard sleepDisabled() == false ||
              (runPmset(["-a", "disablesleep", "0"]) != nil && sleepDisabled() == false)
        else {
            report("\(reason). SleepDisabled reset could not be verified. Retrying.")
            return false
        }

        report("\(reason). Verified SleepDisabled=0.")
        succeeded = applied
        if applied, PowerSource.current() == .battery, lidIsClosed() {
            requestSleep()
        }
        CFRunLoopStop(CFRunLoopGetMain())
        return true
    }

    func sleepDisabled() -> Bool? {
        guard let output = runPmset(["-g"]) else { return nil }
        for line in output.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count == 2, fields[0] == "SleepDisabled" else { continue }
            switch fields[1] {
            case "0": return false
            case "1": return true
            default: return nil
            }
        }
        return nil
    }

    private func runPmset(_ arguments: [String]) -> String? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = arguments
        process.standardOutput = output
        do {
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == EXIT_SUCCESS else { return nil }
            return String(data: data, encoding: .utf8)
        } catch {
            report("pmset failed: \(error.localizedDescription)")
            return nil
        }
    }

    private func lidIsClosed() -> Bool {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != IO_OBJECT_NULL else { return false }
        defer { IOObjectRelease(service) }
        return IORegistryEntryCreateCFProperty(
            service, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? Bool == true
    }

    private func requestSleep() {
        let connection = IOPMFindPowerManagement(kIOMainPortDefault)
        guard connection != IO_OBJECT_NULL else {
            report("Could not connect to power management to request sleep.")
            return
        }
        defer { IOServiceClose(connection) }
        let result = IOPMSleepSystem(connection)
        report("IOPMSleepSystem returned \(result).")
    }

    private func report(_ message: String) {
        print("\(ISO8601DateFormatter().string(from: Date())) \(message)")
        fflush(stdout)
    }
}
