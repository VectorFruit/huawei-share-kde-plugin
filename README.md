# huawei-share-kde-plugin

[![License](https://img.shields.io/badge/license-GPL--3.0--only-blue.svg)](LICENSE)
[![AUR huawei-share-linux](https://img.shields.io/aur/version/huawei-share-linux.svg)](https://aur.archlinux.org/packages/huawei-share-linux)
[![AUR huawei-share-kde-plugin](https://img.shields.io/aur/version/huawei-share-kde-plugin.svg)](https://aur.archlinux.org/packages/huawei-share-kde-plugin)
[![GitHub tag](https://img.shields.io/github/v/tag/VectorFruit/huawei-share-kde-plugin.svg)](https://github.com/VectorFruit/huawei-share-kde-plugin/tags)
[![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-blue.svg)](https://kde.org/plasma-desktop/)
![HarmonyOS 5+](https://img.shields.io/badge/HarmonyOS-5%2B-orange.svg)

> [!IMPORTANT]
> **非官方声明**：本项目是开源社区维护的华为分享（Huawei Share）兼容协议实现方案的 KDE 前端，不是华为官方产品，也不是华为分享的官方客户端或组件，与华为技术有限公司及其关联公司没有隶属、合作、授权或背书关系。“华为”“华为分享”“Huawei Share”等名称与商标归华为所有，此处仅用于说明本实现兼容的协议与功能，不代表华为官方认可或支持。项目不包含华为官方 SDK、专有二进制或反编译代码。

[huawei-share-linux](https://github.com/Octopustank/huawei-share-linux) 的 KDE Plasma 6 前端（面板小部件 + Dolphin 右键菜单），与上游的 [huawei-share-gnome](https://github.com/Octopustank/huawei-share-gnome) 扩展对应。只负责界面和桌面集成，协议实现与常驻服务在主仓库；运行时通过 session D-Bus 连接后端。

## 功能

- **系统托盘小部件**：声明 `X-Plasma-NotificationArea`，安装后自动进入系统托盘（“状态和通知”弹窗，与 KDE Connect 等同级）；也可手动作为独立小部件加到面板或桌面。与 Huawei Share 标志同形的重绘矢量图标显示服务状态；传输中图标呼吸闪烁，有待审批请求时显示红色角标。点击打开弹窗。托盘里显示/隐藏可在 右键托盘 → 系统托盘设置 → 条目 里调整。
- **接收范围切换**：所有人（默认 10 分钟，可配置，带倒计时）/ 仅分享过的设备 / 不可见，与华为分享的可见性设置对应。“不可见”会保存，重启后仍不可见；“所有人”是临时状态，到期回到“仅分享过的设备”。
- **发送**：弹窗里“发送文件…”“发送文件夹…”打开文件选择器，然后弹出目标设备选择窗口，列出当前发现的华为设备（每秒刷新），选中即投送。整批都是图片/视频时默认按图库发送并保留文件修改时间；设置里可强制全部按文件发送。
- **接收审批**：陌生设备请求发送时弹出独立窗口，显示设备名、文件数、总大小和设备指纹，可选“信任并接收 / 仅接收一次 / 拒绝”；120 秒不处理按拒绝。已信任设备自动接收。
- **接收通知**：收到文件后弹出 KDE 通知，标题是文件名（多个文件显示前两个 + “等 N 个文件”），正文是来源设备和保存目录。单个文件提供“打开文件 / 打开文件夹”按钮；点击通知主体的默认动作可在设置里选择。可开启“接收完成后自动打开”（锁屏时不自动打开）。
- **信任设备管理**：弹窗内列出信任设备，可单个移除或两步确认清空。
- **接收目录**：弹窗内显示并可更改，写入后端设置文件重启后继续生效；目录不可用时显示原因并弹通知。
- **网络接口**：弹窗内提供“网络接口”下拉框，可选“自动（优先无线）”或手动指定具体网卡（显示名称、IP、是否无线、是否当前）；更改会写入 `~/.config/huawei-share/interface` 并重启后端服务。命令行对应 `huawei-share-interface list|set <网卡>|auto`。
- **自动拉起后端**：小部件每次会话首次发现 `huawei-share.service` 未运行时自动执行 `systemctl --user start huawei-share.service`，“重试”按钮也会尝试拉起；安装 AUR 包后无需手动 enable 即可使用。
- **Dolphin 右键菜单**：选中文件/文件夹 → 右键 → “华为分享 / Huawei Share” → 发送，弹出目标选择窗口。
- **剪贴板发送**：`huawei-share-clipboard-send` 辅助命令，剪贴板里是文件 URI 时直接发送，纯文本写成临时 `.txt` 发送；可在系统设置里绑定全局快捷键。
- **版本握手**：启动时检查后端 `api_version`，不匹配时禁用所有会改变状态的操作并显示原因，不会猜测兼容。
- 界面支持中文和英文，按系统 locale 选择。

## 截图

<img src="screenshots/main-zh.png" width="360" alt="弹窗主界面"> <img src="screenshots/approval-zh.png" width="430" alt="接收审批">

<img src="screenshots/send-target-zh.png" width="360" alt="选择接收设备"> <img src="screenshots/service-offline-zh.png" width="360" alt="服务未运行提示">

## 依赖

- KDE Plasma 6（本机验证 6.8.4），`kpackagetool6`（plasma-workspace / plasma-sdk）
- `qdbus6`（qt6-tools，Plasma 桌面一般自带）——小部件通过它调用后端 D-Bus
- [huawei-share-linux](https://github.com/Octopustank/huawei-share-linux) 后端常驻服务及其依赖（Python 3.10+、cryptography、dbus-python、PyGObject）
- 辅助脚本只用 Python 标准库；通知用 KNotification（knotifications）
- 不修改系统文件，不需要 root

## AUR 安装（推荐）

本仓库对应的两个 AUR 包（统一用包管理器管理）：

- [`huawei-share-linux`](https://aur.archlinux.org/packages/huawei-share-linux)：后端常驻服务（上游 `huawei-share-linux` 0.2.0 + 发送兼容补丁），安装 `/usr/bin/huawei-share`、`/usr/bin/huawei-share-daemon`、systemd 用户单元和 D-Bus 服务
- [`huawei-share-kde-plugin`](https://aur.archlinux.org/packages/huawei-share-kde-plugin)：本仓库的 Plasma 6 托盘小部件、Dolphin 右键菜单、辅助命令，依赖 `huawei-share-linux`

用 AUR helper 安装：

```sh
yay -S huawei-share-linux huawei-share-kde-plugin
```

或手动构建安装：

```sh
git clone https://aur.archlinux.org/huawei-share-linux.git
(cd huawei-share-linux && makepkg -si)
git clone https://aur.archlinux.org/huawei-share-kde-plugin.git
(cd huawei-share-kde-plugin && makepkg -si)
```

安装后重启 plasmashell（或重新登录）让托盘加载新小部件：

```sh
systemctl --user restart plasma-plasmashell.service
```

小部件发现后端未运行时会自动执行 `systemctl --user start huawei-share.service`（每次会话尝试一次，“重试”按钮同样会拉起），所以不手动启用服务也能用。如果希望每次登录先由 systemd 启动服务（不依赖小部件加载），仍建议：

```sh
systemctl --user enable --now huawei-share.service
```

> 如果之前用 `scripts/install.sh` 或上游 `install-nautilus.sh --with-service` 手动装过，请先清掉用户目录里的同名文件（`~/.local/share/plasma/plasmoids/io.github.vectorfruit.huaweishare/`、`~/.local/bin/huawei-share*`、`~/.config/systemd/user/huawei-share.service`、`~/.local/share/dbus-1/services/io.github.octopustank.HuaweiShare.service` 等），否则用户级文件会覆盖系统包。也可以在装好 AUR 包后运行 `bash packaging/migrate-to-aur.sh` 自动清理并启用服务。

PKGBUILD 源文件在 [`packaging/aur/`](packaging/aur/)（与 AUR 仓库保持同步）；`huawei-share-linux` 额外带 `huawei-share-linux-send-compat.patch`（Mate 80 / HarmonyOS 6 发送兼容 + 失败状态诊断）。

## 手动安装（开发用）
先安装并启动后端服务（见主仓库 README）：

```sh
cd huawei-share-linux
./bin/huawei-share daemon --name "你的电脑名"
```

再安装本插件：

```sh
./scripts/install.sh --dry-run   # 查看将要写哪些文件
./scripts/install.sh             # 安装小部件、图标、Dolphin 菜单、辅助脚本、通知配置
```

安装内容（全部在用户目录）：

| 内容 | 位置 |
| --- | --- |
| Plasma 小部件 | `~/.local/share/plasma/plasmoids/io.github.vectorfruit.huaweishare/` |
| 图标 | `~/.local/share/icons/hicolor/scalable/apps/huawei-share.svg` |
| Dolphin 服务菜单 | `~/.local/share/kio/servicemenus/huawei-share.desktop` |
| 辅助命令 | `~/.local/bin/huawei-share-send`、`~/.local/bin/huawei-share-clipboard-send`、`~/.local/bin/huawei-share-interface` |
| 通知配置 | `~/.local/share/knotifications6/huawei-share.notifyrc` |

卸载：`./scripts/install.sh --uninstall`。

## 使用

1. 安装后小部件自动进入系统托盘（若没出现，注销重登或 `systemctl --user restart plasma-plasmashell.service`）。点击托盘里的图标打开弹窗；也可 右键面板 → 添加小部件 → 搜索 “Huawei Share” 把它作为独立小部件放到面板。
2. 点击图标打开弹窗：切换接收范围、发送文件、更改接收目录、选择网络接口、管理信任设备。多网卡环境如果发现不了手机，在“网络接口”下拉框里选手机所在网段的网卡（或保留“自动（优先无线）”）。
3. Dolphin：设置 → 配置 Dolphin → 上下文菜单 → 勾选 “Huawei Share”，之后右键选中的文件即可发送。
4. 剪贴板快捷键（可选）：系统设置 → 快捷键 → 自定义快捷键 → 新建 → 全局快捷键 → 命令/URL，填 `huawei-share-clipboard-send`（确保 `~/.local/bin` 在 PATH 中）。

首次接收请把手机的华为分享设为“所有人可见”，并在电脑端弹窗里选“信任并接收”登记设备；之后可改回“仅分享过的设备可见”。发送前请解锁手机并打开华为分享页面。

## 设置页

右键小部件 → 配置：

- **全部按文件形式发送**：默认关闭。关闭时纯图片/视频批次进手机图库（带文件修改时间），开启后全部按普通文件发送。
- **点击接收通知时**：打开所在文件夹（默认）或打开文件（仅单个文件时生效，多个文件仍打开文件夹）。
- **接收完成后自动打开**：单个文件用默认应用打开，多个文件打开所在文件夹；锁屏时不自动打开。
- **“所有人”可见时长（分钟）**：默认 10。
- **显示传输通知**：默认开启。

接收目录由后端保存，不在小部件设置里。

## 与后端的关系

小部件不包含协议实现，运行时通过 session D-Bus 调用 `huawei-share-linux` 的常驻服务。接口文档以主仓库 [docs/interface.md](https://github.com/Octopustank/huawei-share-linux/blob/main/docs/interface.md) 为准。

- bus / path / interface：`io.github.octopustank.HuaweiShare` / `/io/github/octopustank/HuaweiShare` / `io.github.octopustank.HuaweiShare`
- 客户端实现是 `package/contents/ui/DBusClient.qml`：用 plasma5support 可执行引擎调 `qdbus6`，按接口文档的约定以 `GetState` 轮询作为信号丢失时的兜底（弹窗/对话框打开或传输中每秒一次，空闲每 3 秒一次），审批、发送请求和传输结果都从状态里按 id/seq 去重处理。
- 期望 `api_version = 1`（`EXPECTED_API_VERSION` 在 `main.qml`）。不匹配时保留状态显示和诊断，禁用模式切换、发送、审批等会改变状态的操作。两个仓库独立发布，接口不兼容时后端递增 `API_VERSION`，本插件同步修改。

## 兼容性与验证状态

- 已在 Plasma 6.8.4（Arch Linux，Wayland）实机验证：小部件被 plasmashell 正常加载并添加到面板，符号图标随主题着色，日志无 QML 错误；弹窗、接收审批、目标选择、设置页、通知均通过离屏渲染截图逐屏验证（见 `screenshots/`）。
- D-Bus 客户端对真实常驻服务做过接口级测试（15 项全部通过）：版本握手、状态轮询、可见性切换与倒计时、RequestSend/SendFiles、RespondApproval、SetReceiveFolder、信任设备管理。
- 支持 HarmonyOS 5 及以上的华为 / 鸿蒙设备（手机、平板）；鸿蒙 4 及以下（安卓底）是另一套华为分享协议，不支持。
- 真机收发依赖后端，验证状态见主仓库 README（上游已实测 HarmonyOS 7 设备双向文件/文件夹传输；另在 Mate 80 Pro Max 上验证了收发和发送兼容补丁）。
- 需要 Plasma 6（QML `PlasmoidItem` API），不支持 Plasma 5；更早的 Plasma 6 版本未逐版本实机验证。

## 排查：手机看不到电脑

1. **确认在同一网段**。多网卡机器（如有线 `192.168.1.x` + Wi-Fi `192.168.3.x`）上游的自动选择按网卡名顺序优先有线，可能把广播发到手机不在的网段；Clash/TUN 虚拟网卡也可能干扰。先用 `huawei-share discover --seconds 15` 看能否发现手机，必要时用 `--address <手机所在网段的本机 IP> --prefix 24` 显式指定。
2. 本仓库提供 `scripts/huawei-share-daemon` 包装脚本：优先选择**无线网卡**（手机通常连 Wi-Fi）、否则回退到默认路由网卡并启动 daemon（DHCP 换 IP 也自适应），适合多网卡机器；可替换 systemd 用户单元里的 `ExecStart`。注意路由 metric 会随重启变化，不要盲目相信“第一条默认路由”。也可以用环境变量 `HUASHARE_IFACE=wlp4s0` 或配置文件 `~/.config/huawei-share/interface`（只写网卡名）强制指定。安装插件后，托盘弹窗里直接有“网络接口”下拉框可切换；命令行用 `huawei-share-interface list|set <网卡>|auto` 效果相同（会重启服务）。
3. 防火墙需放行 UDP 5684 和临时 TCP 端口。
4. 手机需亮屏并打开华为分享页面；首次传输手机侧设为“所有人可见”，电脑侧小部件切到“所有人”。
5. 看服务日志：`journalctl --user -u huawei-share.service -f`。

## 排查：电脑发送到手机失败

- 前缀握手、通道协商、DFile 设置都成功、在预览确认阶段失败（`file preview was not acknowledged`）时，通常是新版 HarmonyOS（如 Mate 80 / HarmonyOS 6）在 `previewOK` 之前发送了较大的头像通知（tag 15，约 114 KB），超过了上游的 64 KB 限制。
- 修复补丁在 [`patches/huawei-share-linux-send-compat.patch`](patches/huawei-share-linux-send-compat.patch)：放宽头像通知大小与 `previewOK` 字段匹配（按存在性识别，兼容旧设备与 MatePad），并把发送失败时的子进程状态持久化到 `~/.cache/huawei-share-debug/last-send-state.json` 便于诊断。
- 应用：`cd huawei-share-linux && git apply ../patches/huawei-share-linux-send-compat.patch`，然后 `systemctl --user restart huawei-share.service`。

## 已知限制

继承后端的限制（详见主仓库 README）：只支持同一局域网；手机需亮屏并打开华为分享页面；空目录不发送；目标系统为 HarmonyOS 5 及以上（鸿蒙 5/6/7 等，非安卓底），鸿蒙 4 及以下（安卓底）不支持；首次传输需“所有人可见”。

## 许可

GPL-3.0-only，详见 [LICENSE](LICENSE) 与 [NOTICE.md](NOTICE.md)。
