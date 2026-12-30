# 来源与许可说明

本仓库是 [huawei-share-linux](https://github.com/Octopustank/huawei-share-linux) 的 KDE Plasma 6 前端，
与上游的 GNOME 扩展 [huawei-share-gnome](https://github.com/Octopustank/huawei-share-gnome) 对应。

- 本仓库的 QML 界面、D-Bus 客户端（qdbus6 轮询实现）、Dolphin 服务菜单、辅助脚本和安装脚本为另行编写，许可 GPL-3.0-only。
- 协议实现与常驻服务不在本仓库：来自 huawei-share-linux，其协议代码源自 anDrop（GPL-3.0-only），详见上游 `NOTICE.md`。
- D-Bus 接口契约以 huawei-share-linux `docs/interface.md` 为准；本插件期望 `api_version = 1`，不匹配时禁用会改变状态的操作。
- `package/contents/icons/` 下的图标为按 Huawei Share 标志几何形状（中心点 + 两侧双弧线）手工重绘的矢量图，用于兼容性与功能识别，未提取或使用华为官方图标素材文件；“Huawei Share” 标志与商标归华为所有。
- “华为”“华为分享”“Huawei Share”等名称与商标归华为所有，此处仅用于说明兼容的协议与功能。
