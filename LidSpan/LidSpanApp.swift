import AppKit
import Combine
import ServiceManagement
import SwiftUI

@main
struct LidSpanApp: App {
    static let service = SMAppService.daemon(plistName: "com.stanleycocos.lidspan.daemon.plist")
    @NSApplicationDelegateAdaptor private var menuBar: MenuBarController

    var body: some Scene {
        Window("LidSpan", id: "status") {
            ServiceWindow { openStatusWindow in
                menuBar.openStatusWindow = openStatusWindow
            }
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
private final class MenuBarController: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    var openStatusWindow: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let autosaveName = "LidSpan.Status"
        if #available(macOS 26.0, *) {
            // Seed AppKit's saved position to avoid starting under the notch on crowded menu bars.
            // Leave an existing position in place so users can rearrange the item.
            let positionKey = "NSStatusItem Preferred Position \(autosaveName)"
            let defaults = UserDefaults.standard
            if defaults.object(forKey: positionKey) == nil {
                defaults.set(300.0, forKey: positionKey)
            }
        }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = autosaveName
        if let image = NSImage(systemSymbolName: "bolt.circle.fill", accessibilityDescription: "LidSpan") {
            image.isTemplate = true
            item.button?.image = image
        } else {
            item.button?.title = "LS"
        }
        item.button?.setAccessibilityLabel("LidSpan")
        item.button?.toolTip = "打开 LidSpan"
        item.button?.target = self
        item.button?.action = #selector(showStatusWindow)
        statusItem = item
    }

    @objc private func showStatusWindow() {
        openStatusWindow?()
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

private struct ServiceWindow: View {
    let connectMenuBar: (@escaping () -> Void) -> Void
    @Environment(\.openWindow) private var openWindow
    @StateObject private var model = ServiceModel()
    private let refresh = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            HStack(spacing: 12) {
                statusCard("当前供电", value: model.power.label,
                           symbol: model.power == .adapter ? "bolt.fill" : "battery.50percent",
                           color: .teal)
                statusCard("后台服务批准", value: model.serviceLabel,
                           symbol: model.status == .enabled ? "checkmark.shield.fill" : "shield",
                           color: model.status == .requiresApproval ? .orange : .blue)
            }

            Label("当前为验证版，系统睡眠设置保持原样。", systemImage: "info.circle")
                .font(.callout)
                .foregroundStyle(.secondary)

            if let errorMessage = model.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            Divider()
            HStack(spacing: 10) {
                Button("后台设置…") { SMAppService.openSystemSettingsLoginItems() }
                Spacer()
                if model.status == .enabled || model.status == .requiresApproval {
                    Button("取消注册") { model.updateRegistration(register: false) }
                } else {
                    Button("注册后台服务") { model.updateRegistration(register: true) }
                        .buttonStyle(.borderedProminent)
                }
            }
            .controlSize(.large)
        }
        .padding(24)
        .frame(width: 500)
        .onAppear { connectMenuBar { openWindow(id: "status") } }
        .onReceive(refresh) { _ in model.refreshStatus() }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("LidSpan")
                    .font(.system(size: 25, weight: .semibold))
                Text("供电与后台服务")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.76))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(
                    colors: [Color(red: 0.06, green: 0.12, blue: 0.23),
                             Color(red: 0.06, green: 0.25, blue: 0.29)],
                    startPoint: .leading, endPoint: .trailing
                ))
        }
    }

    private func statusCard(_ title: String, value: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(title).foregroundStyle(.secondary)
            } icon: {
                Image(systemName: symbol).foregroundStyle(color)
            }
            .font(.callout)
            Text(value).font(.headline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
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
