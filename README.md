# LidSpan

**A macOS menu bar app for running local services on a plugged-in MacBook with the lid closed.**

LidSpan is being built for headless clamshell mode: close your MacBook while it’s plugged in and keep your local web server, SSH session, or long-running job going, even without an external display. When you unplug the charger with the lid closed, LidSpan is intended to restore normal macOS sleep.

[中文介绍](#中文介绍) · [Build from source](#build-from-source) · [Validation notes](docs/m1-pro-validation.md) · [Releases](https://github.com/StanleyCocos/lidspan/releases)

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

Click the **lightning-bolt icon** in the menu bar to reopen the status window. Use the registration button in the window to try the background service. macOS may ask an administrator to approve it in System Settings.

## 中文介绍

**LidSpan 是面向 MacBook 合盖保活的原生 macOS 菜单栏应用。** 项目目标是在插电且没有外接显示器时，让开发服务、SSH 会话和长任务在合盖后继续运行，合盖拔电后恢复系统休眠。

当前验证版可从菜单栏的**圆形闪电图标**打开状态窗口，查看供电来源和后台批准状态。菜单栏入口和后台注册已在 **M1 Pro · macOS 26.6.1** 上验证，插电合盖、合盖拔电和重启自启仍待真机测试。参见[真机验证记录](docs/m1-pro-validation.md)和 [v0.1 开发计划](docs/superpowers/plans/2026-12-19-lidspan-v0.1.md)。

如果你有不同的 MacBook、macOS 版本或扩展坞环境，欢迎在 [GitHub Issues](https://github.com/StanleyCocos/lidspan/issues) 分享机型、系统版本与供电方式。
