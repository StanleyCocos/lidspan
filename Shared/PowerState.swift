import IOKit
import IOKit.ps

enum PowerSource: String {
    case adapter, battery, unknown

    static func current() -> Self {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let value = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue()
        else { return .unknown }

        switch value as String {
        case kIOPSACPowerValue: return .adapter
        case kIOPSBatteryPowerValue: return .battery
        default: return .unknown
        }
    }

    var label: String {
        switch self {
        case .adapter: return "电源适配器"
        case .battery: return "电池"
        case .unknown: return "未知"
        }
    }
}
