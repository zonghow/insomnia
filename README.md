# StayAwake

一个原生 macOS 菜单栏应用：

- 启动后只显示托盘图标，不显示 Dock 图标
- 菜单里有 `On` 和 `Off`
- 菜单里可以配置 `Launch at Login`
- 菜单里提供 15 分钟、30 分钟、1 小时、2 小时的快捷常亮选项，也可以手动输入分钟数，到时自动关闭
- 默认状态是 `On`
- `On` 时通过 macOS 电源断言保持屏幕常亮，并阻止空闲休眠

## 开发方式

- 语言：Swift 6
- UI：AppKit `NSStatusBar` / `NSMenu`
- 防休眠：`IOKit.pwr_mgt`
- 开机启动：`~/Library/LaunchAgents`

## 功能说明

- `On`：立即开启常亮，直到手动切到 `Off`
- `Keep Awake for 15 Minutes / 30 Minutes / 1 Hour / 2 Hours`：一键开启对应时长的倒计时常亮
- `Keep Awake for Minutes...`：手动输入分钟数后开始倒计时，到时自动关闭
- `Launch at Login`：设置登录后自动启动

说明：

- `Launch at Login` 会在当前用户目录下写入一个 `LaunchAgent`
- 如果你之后移动了 `StayAwake.app`，请重新关闭再开启一次 `Launch at Login`
- 为了让开机启动更稳定，建议把 `StayAwake.app` 放到 `/Applications`

## 构建

```bash
./Scripts/build-app.sh
```

构建完成后会生成：

```text
build/StayAwake.app
```

双击 `build/StayAwake.app` 或执行下面命令即可启动：

```bash
open build/StayAwake.app
```
