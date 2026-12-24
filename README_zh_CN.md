<div align="center">

<img src="assets/images/icon.png" alt="艾弧VPN" width="88">

# 艾弧VPN

基于 [FlClash](https://github.com/concord-net/FlClash) 二次开发的多平台代理客户端，内置 Xboard 账号与套餐体系，采用 Concord 内核与极致液态玻璃视觉体验。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/aihu2020/aihu_panelx?style=flat-square&label=release)](https://github.com/aihu2020/aihu_panelx/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/aihu2020/aihu_panelx/total?style=flat-square&logo=github)](https://github.com/aihu2020/aihu_panelx/releases)
[![License](https://img.shields.io/github/license/aihu2020/aihu_panelx?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-aihu001-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/aihu001)

[下载](#下载) · [二改改动说明](#二改改动说明) · [从源码构建](#从源码构建) · [原版项目地址](https://github.com/concord-net/FlClash)

</div>

## 原项目声明与致谢

本项目基于开源项目 **[FlClash](https://github.com/concord-net/FlClash)** 进行二次开发，底层代理内核来自 **[Concord](https://github.com/concord-net/concord)**，界面组件库来自 **[prism_ui](https://github.com/chen08209/prism_ui)**。

衷心感谢原作者及上游社区的开源贡献。本项目继续遵循 [GPL-3.0 开源协议](LICENSE) 发布。

## 二改改动说明

相较于原版 FlClash，**艾弧VPN** 进行了以下深度定制与优化：

- **Xboard 面板一体化接入**
  - 内置登录、注册、邮箱验证码与找回密码完整流程，登录后自动同步订阅配置。
  - 集成套餐浏览、优惠券抵扣、余额购买、订单管理、CDK 余额充值与兑换、系统公告查看及账号信息管理。
- **全新品牌视觉与全局背景**
  - 全平台软件名称统一更改为 **艾弧VPN**（含 Android、Windows、macOS、Linux、托盘提示、登录页、免责声明与关于页）。
  - 全平台替换软件图标（包含 Android 自适应图标/启动页/TV 图标、Windows `.ico`、macOS `AppIcon.icon`、Linux 图标及登录页/关于页 Logo）。
  - 新增全局自定义壁纸背景，并配合明暗主题自适应遮罩与重绘隔离，兼顾美观与文字可读性。
- **主题默认配置优化**
  - 「工具 - 主题」默认启用：**悬浮底栏**、**淡入选项卡动画**、**液态玻璃（极致）**、**列表填充图标**。
- **交互与菜单精简**
  - 移除初次打开软件时的免责声明阻塞弹窗确认（仍可在「工具 - 免责声明」中查阅）。
  - 隐藏「工具 - 备份与恢复」菜单项。
- **独立包名与更新源定制**
  - Android 安装包名改为 `com.aihu.panex`，可与原版 FlClash 共存互不冲突。
  - 自动检查更新与「关于 - 更多 - 项目」指向本仓库 [`aihu2020/aihu_panelx`](https://github.com/aihu2020/aihu_panelx)，Telegram 链接更新为 [`https://t.me/aihu001`](https://t.me/aihu001)，「其他贡献者」保留 `AiHu` 及专属头像。

## 下载

前往 [GitHub Releases](https://github.com/aihu2020/aihu_panelx/releases/latest) 获取最新版本安装包。

| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android | `arm64` / `armv7` / `amd64` APK | 包名 `com.aihu.panex`，绝大多数手机选择 `arm64`。 |
| Windows 10 及以上 | 安装版（`.exe`）或便携版（`.zip`），x64 | 支持系统代理与 TUN 模式。 |
| macOS 12 及以上 | Apple Silicon（`arm64`）DMG | 首次打开说明见下方。 |
| Linux | `.deb`、`.rpm` 与 AppImage（x64） | 托盘图标基于 StatusNotifierItem。 |

**macOS 首次打开**

应用未经 Apple 公证，首次拖入“应用程序”后如系统拦截，可在终端运行：

```bash
xattr -dr com.apple.quarantine /Applications/FlClash*.app
```

或在「系统设置 → 隐私与安全性」中点击“仍要打开”。

## Android 自动化

Tasker、MacroDroid 等自动化工具可通过 `com.aihu.panex` 的 Action 启动、停止或切换代理：

```text
com.aihu.panex.action.START
com.aihu.panex.action.STOP
com.aihu.panex.action.TOGGLE
```

也可通过 adb 触发：

```bash
adb shell am start -a com.aihu.panex.action.TOGGLE
```

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（CI 使用 3.50.3）、[Go](https://go.dev/dl/) 1.27 及 [Rust](https://rustup.rs/)。

```bash
git clone --recursive https://github.com/aihu2020/aihu_panelx.git
cd aihu_panelx
flutter pub get
dart tool/package.dart android   # 或 windows、macos、linux
```

构建产物将输出至 `dist/` 目录。

## 反馈与交流

- Telegram：[https://t.me/aihu001](https://t.me/aihu001)
- GitHub 仓库与发布页：[https://github.com/aihu2020/aihu_panelx](https://github.com/aihu2020/aihu_panelx)

## 许可证

本项目以 [GPL-3.0 协议](LICENSE) 发布。上游原项目地址：[concord-net/FlClash](https://github.com/concord-net/FlClash)。
