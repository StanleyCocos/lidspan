<p align="center"><img src="LidSpan/Assets.xcassets/AppIcon.appiconset/LidSpan.png" width="96" alt="LidSpan app icon: a closed MacBook and a mint lightning bolt"></p>

# LidSpan

**A macOS menu bar app for running local services on a plugged-in MacBook with the lid closed.**

LidSpan is being built for headless clamshell mode: close your MacBook while it’s plugged in and keep your local web server, SSH session, or long-running job going, even without an external display. When you unplug the charger with the lid closed, LidSpan is intended to restore normal macOS sleep.

[中文介绍](#中文介绍) · [Build from source](#build-from-source) · [Setup](#setup) · [设置步骤](#设置步骤) · [Releases](https://github.com/StanleyCocos/lidspan/releases)

<p align="center"><img src="docs/images/status-window.png" width="500" alt="LidSpan status window showing AC power, background approval and setup controls"></p>

## What works today

LidSpan is in development. The current build includes a native SwiftUI status window and a lightning-bolt menu bar icon. The window shows whether the Mac is on AC power or battery and whether macOS has approved the background service. The bundled service uses IOKit to observe power-source changes and Service Management to register with macOS.

| Capability | Status |
| --- | --- |
| Menu bar icon and status window | Verified on M1 Pro, macOS 26.6.1 |
| Background service registration and launch | Verified on M1 Pro, macOS 26.6.1 |
| Keep a plugged-in MacBook awake with the lid closed | Hardware validation pending |
| Restore sleep when unplugged with the lid closed | Hardware validation pending |
| Start the background service after reboot | Hardware validation pending |

The current app observes power changes and leaves system sleep settings unchanged. The Xcode project targets macOS 13 and later. The table records actual hardware verification, with other MacBook models, Intel Macs, and other macOS versions still pending. Packaged `.app.zip` downloads are planned for [GitHub Releases](https://github.com/StanleyCocos/lidspan/releases) after validation.

## Build from source

Use Xcode on an Apple silicon Mac. The commands below build the current validation app.

```sh
git clone https://github.com/StanleyCocos/lidspan.git
cd lidspan
xcodebuild -project LidSpan.xcodeproj -scheme LidSpan -configuration Debug \
  -derivedDataPath build -destination 'platform=macOS,arch=arm64' build
open build/Build/Products/Debug/LidSpan.app
```

## Setup

1. **Open the status window.** Click the circular lightning-bolt icon <img src="docs/images/menu-bar-icon.png" width="26" alt="LidSpan menu bar icon"> in the macOS menu bar.
2. **Register the background service.** Click **注册后台服务** (Register Background Service). If the window shows **等待管理员批准** (Awaiting Administrator Approval), click **后台设置…** (Background Settings) and allow LidSpan under **System Settings → General → Login Items & Extensions**. An administrator may need to approve the change. [Apple’s background activity settings](https://support.apple.com/en-gb/guide/mac-help/-mtusr003/mac)
3. **Check the status.** Return to LidSpan and confirm that **后台服务批准** (Background Approval) reads **已批准** (Approved). Click **取消注册** (Unregister) to remove the background service registration.

On macOS 26, if the icon is hidden, open **System Settings → Menu Bar → Allow in the Menu Bar** and enable LidSpan. Hold **⌘** while dragging the icon to move it. The menu bar item is available while the LidSpan app is running. [Apple’s menu bar settings](https://support.apple.com/en-mt/guide/mac-help/mchlad96d366/27/mac/27) · [Apple’s status menu shortcuts](https://support.apple.com/en-afri/guide/mac-help/mchlp1446/mac)

## 中文介绍

**LidSpan 是面向 MacBook 合盖保活的原生 macOS 菜单栏应用。** 项目目标是在插电且没有外接显示器时，让开发服务、SSH 会话和长任务在合盖后继续运行，合盖拔电后恢复系统休眠。

当前验证版可从菜单栏的**圆形闪电图标**打开状态窗口，查看供电来源和后台批准状态。菜单栏入口和后台注册已在 **M1 Pro · macOS 26.6.1** 上验证，插电合盖、合盖拔电和重启自启仍待真机测试。参见[真机验证记录](docs/m1-pro-validation.md)和 [v0.1 开发计划](docs/superpowers/plans/2026-12-19-lidspan-v0.1.md)。

### 设置步骤

1. 点击菜单栏的**圆形闪电**，打开 LidSpan 状态窗口。
2. 点击**注册后台服务**。如果显示「等待管理员批准」，点击**后台设置…**，在「系统设置 → 通用 → 登录项与扩展」中允许 LidSpan 在后台运行。系统可能要求管理员批准。
3. 返回窗口，确认「后台服务批准」显示**已批准**。需要移除后台注册时，点击**取消注册**。

macOS 26 上如果找不到闪电图标，打开「系统设置 → 菜单栏 → 允许在菜单栏显示」，确认 LidSpan 已开启。按住 **⌘** 拖动图标可调整位置。

如果你有不同的 MacBook、macOS 版本或扩展坞环境，欢迎在 [GitHub Issues](https://github.com/StanleyCocos/lidspan/issues) 分享机型、系统版本与供电方式。
