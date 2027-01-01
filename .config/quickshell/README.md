# Quickshell Command Center

[设计与验收](DESIGN.md) · Hyprland / Wayland · 原生 QML

本分支替换整个 Quickshell 目录。启动后默认隐藏，不再加载 Bar。Hyprland 登录时启动 Quickshell，由它接管桌面通知。仓库同步脚本会逐文件链接，试用时建议在独立 checkout 中按路径启动，避免影响现有桌面。

## 图标字体

首次使用前执行 `paru -S --needed ttf-lucide-font`，用 `fc-match -f '%{family}\n' lucide` 确认返回 lucide。安装后重启已有的 Quickshell 进程。

Shell 图标从 `theme/Icons.qml` 取码位，由 `components/Icon.qml` 渲染。新增图标时查 [lucide-static 的码位表](https://unpkg.com/lucide-static@1.97.0/font/codepoints.json)。应用列表继续使用 Papirus，托盘显示应用提供的图标。

## 试运行

当前会话若已运行 Dunst，先执行 `pkill -x dunst`，再启动或重启 Quickshell。同一会话只运行一个通知服务。在仓库根目录执行，保持该终端运行。

```sh
qs -p "$PWD/.config/quickshell/shell.qml"
```

在同一目录的另一个终端调用。已通过同一路径启动时无需重复启动。

```sh
qs -p "$PWD/.config/quickshell/shell.qml" ipc call center toggle
qs -p "$PWD/.config/quickshell/shell.qml" ipc call center close
```

第一条切换显示，第二条可从外部强制收起。Esc 逐层返回。停止试运行可在第一个终端按 Ctrl+C。后续 Super 绑定应调用 toggle，先处理原 Rofi 绑定冲突。图层命名空间为 `quickshell-center`，仓库的 `hypr/decoration.lua` 已按此名称启用模糊。确保该文件已加载，执行 `hyprctl reload`，再用 `hyprctl configerrors` 检查。模糊强度沿用全局 size 3、passes 1。

## 使用

- 键入应用名的连续子串。↑ ↓ 选项，PageUp / PageDown 或滚轮翻页，Ctrl+U 清空，Enter 或单击启动。空查询展示全部可见应用。
- 在当前聚焦的显示器打开。按当前窗口的逻辑尺寸缩放，不重复乘 Hyprland scale。3440 × 1440 下布局宽 2560、搜索框宽 800。3840 × 2400 在 scale 2 下布局宽 1920、搜索框宽 600。可在 `theme/Theme.qml` 调整 userScale，小屏会限制放大倍数以容纳两侧内容。
- 左侧为时间、日期、当前显示器已有工作区及 MPRIS 播放器。工作区按编号从上到下排列，点击切换，播放按钮控制首个正在播放的播放器或列表首项。
- 右侧显示音量、电池百分比、网络名称和蓝牙连接数。缺少对应设备时隐藏仪表。音量打开 pavucontrol，网络和蓝牙分别通过 Ghostty 打开 nmtui、bluetui。
- 点击活动图标查看活跃 PipeWire 连接的应用端点，列表随连接状态更新。麦克风仅匹配 Audio/Source 到音频采集流的直接连接；视频匹配 Video/Source 到 Stream/Input/Video 的活跃连接，包含摄像头和屏幕共享。虚拟设备、间接连接、非 PipeWire 捕获及不可见节点可能导致遗漏或误判；不宜作为隐私保证。
- 托盘默认显示提亮的灰度图标，悬停时恢复原色。Qt 软件渲染时保留原色。支持左键、右键菜单、中键和滚轮。自绘菜单用 ↑ ↓ 选择，Enter 或空格执行，→ 进入子菜单，← 或 Esc 逐级返回。点击外部关闭。右下角会话操作会真实执行，锁屏直接生效，其余需点击确认。
- 建议安装 Geist Pixel 和 Papirus，中文依赖系统 LXGW 字体回退。无需 Python 或 PySide。

## 文件与边界

- `shell.qml` 管理窗口、IPC、焦点、启动、会话和弹层。
- `views/` 放置主视图。Launcher 管理过滤、分页和输入，Hud 绑定系统服务。
- `components/` 提供可复用的 Action、Gauge、Icon 和 Label 控件。
- `theme/` 集中定义主题样式（Theme）、布局尺寸（Metrics）和图标码位（Icons）。

- `services/` 中 Activities 跟踪 PipeWire 连接，Notifications 管理当前通知和计时。
- `views/NotificationToast.qml` 显示通知，`components/TrayMenu.qml` 和 `TrayMenuItem.qml` 渲染托盘菜单。

## 通知

通知显示在当前聚焦屏幕下方中央。新通知覆盖旧通知，不保留历史。Low、Normal、Critical 分别显示 3、5、10 秒，悬停暂停计时，移开后继续，单击关闭。可用 libnotify 测试。

```sh
notify-send -u low -i dialog-information "Low" "Hover to pause"
notify-send -u normal "Normal" "Click to dismiss"
notify-send -u critical "Critical" "Replaces the previous notification"
```

启动后先静默采集约一秒。麦克风和视频按应用标识或名称合并，首条流开始和最后一条流结束时提示。300 ms 内的变化合并处理，短暂连接可能不显示。播放活动仅在 HUD 展示。
