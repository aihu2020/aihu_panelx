<div align="center">

<img src="assets/images/icon.png" alt="艾弧VPN" width="88">

# 艾弧VPN

基于 [FlClash](https://github.com/concord-net/FlClash) 二次开发的多平台代理客户端，内置 Xboard 账号与套餐体系，采用 Concord 内核与 Liquid Glass 视觉体验。

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/aihu2020/aihu_panelx?style=flat-square&label=release)](https://github.com/aihu2020/aihu_panelx/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/aihu2020/aihu_panelx/total?style=flat-square&logo=github)](https://github.com/aihu2020/aihu_panelx/releases)
[![License](https://img.shields.io/github/license/aihu2020/aihu_panelx?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-aihu001-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/aihu001)

[Download](#download) · [Customizations](#customizations) · [Build from source](#build-from-source) · [Upstream Project](https://github.com/concord-net/FlClash)

</div>

## Upstream & Attribution

This project is a customized fork based on the open-source project **[FlClash](https://github.com/concord-net/FlClash)**, powered by the **[Concord](https://github.com/concord-net/concord)** core and the **[prism_ui](https://github.com/chen08209/prism_ui)** component library.

All credit for the upstream proxy client architecture, core integration, and UI framework belongs to the original authors. This repository continues to be distributed under the [GPL-3.0 license](LICENSE).

## Customizations

Compared to upstream FlClash, **艾弧VPN** includes the following customizations:

- **Xboard Account & Subscription Integration**:
  - Built-in login, registration, email verification, and password reset flow (`XboardAuthGatePage`).
  - Integrated subscription plans, coupon codes, order management, CDK balance top-up / redemption, system announcements, and automatic subscription syncing.
- **Branding & Visual Refresh**:
  - Rebranded as **艾弧VPN** across Android, Windows, macOS, Linux, tray tooltip, login screen, disclaimer, and About page.
  - Replaced all platform application icons (Android adaptive/legacy/TV/splash, Windows `.ico`, macOS `AppIcon.icon`, Linux icon, and in-app logo).
  - Added a global custom wallpaper background with light/dark adaptive readability scrim across pages, sidebar, and login screen.
- **Default Theme Tuning**:
  - Floating bottom navigation bar enabled by default.
  - Fade tab transition animation enabled by default.
  - Ultra Liquid Glass effect (`LiquidGlassMode.ultra`) enabled by default.
  - Filled list prefix icons enabled by default.
- **Streamlined Experience**:
  - Removed the blocking first-launch disclaimer confirmation dialog (the disclaimer remains viewable in Tools → Disclaimer).
  - Hid the Backup & Restore entry from the Tools menu.
- **Independent Package & Update Channel**:
  - Android application ID changed to `com.aihu.panex`, allowing side-by-side installation with upstream FlClash.
  - Self-update checks and About links point to [`aihu2020/aihu_panelx`](https://github.com/aihu2020/aihu_panelx), Telegram points to [`https://t.me/aihu001`](https://t.me/aihu001), and the contributor card features `AiHu`.

## Download

Get the latest release from [GitHub Releases](https://github.com/aihu2020/aihu_panelx/releases/latest).

| Platform | Packages | Notes |
| --- | --- | --- |
| Android | APK (`arm64` / `armv7` / `amd64`) | Package ID: `com.aihu.panex`. Most modern phones use `arm64`. |
| Windows 10 and later | Installer (`.exe`) or portable `.zip` (`amd64`) | Includes system proxy and TUN helper support. |
| macOS 12 and later | DMG (`arm64` Apple Silicon) | See first-launch note below. |
| Linux | `.deb`, `.rpm`, and AppImage (`amd64`) | Tray uses StatusNotifierItem. |

**macOS first launch**

If macOS blocks the unsigned app on first launch, run:

```bash
xattr -dr com.apple.quarantine /Applications/FlClash*.app
```

or allow it in **System Settings → Privacy & Security**.

## Automation on Android

Tasker, MacroDroid, or `adb` can trigger proxy actions using the `com.aihu.panex` package ID:

```text
com.aihu.panex.action.START
com.aihu.panex.action.STOP
com.aihu.panex.action.TOGGLE
```

```bash
adb shell am start -a com.aihu.panex.action.TOGGLE
```

## Build from source

Requires [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (release CI uses 3.50.3), [Go](https://go.dev/dl/) 1.27, and [Rust](https://rustup.rs/).

```bash
git clone --recursive https://github.com/aihu2020/aihu_panelx.git
cd aihu_panelx
flutter pub get
dart tool/package.dart android   # or windows, macos, linux
```

Packages are written to `dist/`.

## Support

- Telegram: [https://t.me/aihu001](https://t.me/aihu001)
- Issues & Releases: [https://github.com/aihu2020/aihu_panelx](https://github.com/aihu2020/aihu_panelx)

## License

Released under the [GPL-3.0 license](LICENSE). Upstream project: [concord-net/FlClash](https://github.com/concord-net/FlClash).
