# M1 Pro 真机验证

设备为 MacBookPro18,3（Apple M1 Pro），macOS 26.6.1（25G76）。

| 项目 | 结果 |
| --- | --- |
| 原生 App 和内嵌 daemon | arm64 构建通过，校验 App 签名及内嵌 plist，窗口显示当前为适配器供电。 |
| 后台注册与运行 | 2026-12-19 已通过本机验证。窗口显示已批准，`launchctl print system/com.stanleycocos.lidspan.daemon` 显示由 Service Management 管理且正在运行。系统日志记录启动 PID 92853 和适配器供电。 |
| 无外接屏，插电合盖 | 待物理测试。 |
| 合盖拔电 | 待物理测试。 |
| 重启自动运行 | 待重启测试。 |
| 其他机型与系统版本 | 待验证。 |

## 电源验证

这一步用短时工具独立验证睡眠开关。后台注册验证包继续只记录供电，避免后台服务与短时工具同时改设置。

1. 断开外接屏和扩展坞，保留直连电源。
2. 在 Terminal 执行 `./Tools/run-power-probe.sh`，按提示输入本机管理员密码。看到 `SleepDisabled=1` 后合盖。
3. 合盖保持插电约 30 秒，再拔下电源，保持合盖约 30 秒后打开。
4. 保留脚本输出及它打印的记录目录。用 `heartbeat.txt` 和 `pmset -g log` 检查插电时是否持续运行，以及拔电后是否发生了系统睡眠。

工具在转电池、供电未知、超时或收到常规终止信号时恢复并核实设置。若因强制杀死进程等原因中断，先执行 `pmset -g`。本机测试前基线是 `SleepDisabled 0`，如果仍为 1，用 `sudo pmset -a disablesleep 0` 恢复并回读。

## 重启验证

重启后先不要打开 LidSpan 窗口。检查 `launchctl print system/com.stanleycocos.lidspan.daemon` 是否显示运行，并用本次启动后的 `LidSpanDaemon` 系统日志核对。此项验证后台注册持久化，保活集成完成后还要复验插电和电池两种开机状态。
