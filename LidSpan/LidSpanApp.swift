import AppKit
import Combine
import ServiceManagement
import SwiftUI

@main
struct LidSpanApp: App {
    static let service = SMAppService.daemon(plistName: "com.stanleycocos.lidspan.daemon.plist")

    var body: some Scene {
        Window("LidSpan", id: "status") { ServiceWindow() }
            .windowResizability(.contentSize)

        MenuBarExtra("LidSpan", systemImage: "laptopcomputer") {
            StatusMenu()
        }
    }
}

private struct StatusMenu: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("打开 LidSpan") {
            openWindow(id: "status")
            if #available(macOS 14.0, *) {
                NSApp.activate()
            } else {
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
}

private struct ServiceWindow: View {
    @StateObject private var model = ServiceModel()
    private let refresh = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("后台注册验证").font(.headline)
            LabeledContent("供电", value: model.power.label)
            LabeledContent("后台批准", value: model.serviceLabel)
            Text("此验证包只记录供电变化和后台启动，睡眠设置保持原样。")
                .foregroundStyle(.secondary)

            if let errorMessage = model.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }

            HStack {
                if model.status == .enabled || model.status == .requiresApproval {
                    Button("取消注册") { model.updateRegistration(register: false) }
                } else {
                    Button("注册后台服务") { model.updateRegistration(register: true) }
                }
                if model.status == .requiresApproval {
                    Button("打开系统设置") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
        }
        .padding(24)
        .frame(width: 460)
        .onReceive(refresh) { _ in model.refreshStatus() }
    }
}

@MainActor
private final class ServiceModel: ObservableObject {
    @Published private(set) var status = LidSpanApp.service.status
    @Published private(set) var power = PowerSource.current()
    @Published private(set) var errorMessage: String?

    var serviceLabel: String {
        switch status {
        case .notRegistered: return "未注册"
        case .enabled: return "已批准"
        case .requiresApproval: return "等待管理员批准"
        case .notFound: return "找不到后台组件"
        @unknown default: return "未知"
        }
    }

    func updateRegistration(register: Bool) {
        errorMessage = nil
        do {
            if register {
                try LidSpanApp.service.register()
            } else {
                try LidSpanApp.service.unregister()
            }
        } catch {
            refreshStatus()
            if !register || status != .requiresApproval {
                errorMessage = error.localizedDescription
            }
        }
        refreshStatus()
    }

    func refreshStatus() {
        status = LidSpanApp.service.status
        power = PowerSource.current()
    }
}
