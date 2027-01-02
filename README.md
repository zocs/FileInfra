# FileInfra

**Share a folder. Open a browser. Transfer files.**

[GitHub downloads](https://github.com/zocs/FileInfra/releases) · [Gitee downloads](https://gitee.com/zocs/FileInfra/releases) · [中文](README_zh.md) · [Changelog](CHANGELOG.md) · [Privacy](PRIVACY.md)

Install FileInfra on one device; everyone else uploads and downloads through a browser. Transfers stay on your LAN or VPN. No account or cloud relay is required. Built with Flutter and [dufs](https://github.com/sigoden/dufs).

## See it in action

| Share files | Scan and connect | Settings |
|:---:|:---:|:---:|
| <img src="assets/screenshots/en/home.png" width="250" alt="FileInfra sharing files"> | <img src="assets/screenshots/en/qr.png" width="250" alt="Share QR code"> | <img src="assets/screenshots/en/settings.png" width="250" alt="FileInfra settings"> |

Screenshots are from the current app on the iOS simulator. iOS remains experimental.

## Get started

1. Download a package for your device.
2. Select a folder or single file and tap **Start Server**.
3. Open the displayed URL (including its port) on another device, or scan the QR code.
4. Transfer files, then stop the server when finished.

Both devices need a route to each other: the same Wi-Fi, a hotspot or your own VPN works.

## Features

- Share folders or files; allow uploads, deletion, search and archive downloads as needed.
- Protect the file server with a username and password.
- Open the separate **Tools** page from its address button to exchange text and generate QR codes offline.
- Review transfer logs; choose English, 简体中文 or 繁體中文 and light/dark themes.
- Use desktop drag-and-drop and tray controls, or Android notification and Quick Settings controls.

## Packages

| Platform | Download | Notes |
|---|---|---|
| Windows x64 | setup .exe or portable .zip | Windows 10+; VC++ runtime included |
| Android | universal or per-ABI .apk | Android 7+; keep the same APK variant when updating |
| Linux x64 / ARM64 | .AppImage, .deb, .tar.gz | Desktop libraries required; x64 compat targets older systems |
| macOS Intel / Apple Silicon | macos-x64.zip / macos-arm64.zip | macOS 13+; see the first-launch instructions below |
| iOS | [Unsigned IPA](https://github.com/zocs/FileInfra/releases/latest) | iOS 15+; sign and install with [Sideloadly](https://sideloadly.io/) or [AltStore](https://altstore.io/); simulator foreground sharing verified; device testing pending |

F-Droid metadata is prepared; the app is not listed yet. Flutter does not support Windows 32-bit x86.

## Ports and access

The Apple-platform development version defaults to **5010 on macOS/iOS**, while other platforms use **5000**. This avoids macOS Control Center/AirPlay Receiver's usual 5000 listener. Saved Apple-platform defaults migrate once to 5010; other custom ports are preserved. If a port is busy, the app shows the next available one. Tools normally uses the file port + 2000 (5010 → 7010). Use the actual address shown in the app.

FileInfra uses **HTTP** and listens on all IPv4 interfaces. Use a trusted network or VPN. The file-server password **does not protect the Tools/clipboard page**: anyone who can reach it may read or replace shared text. Avoid sharing secrets there. See [Privacy](PRIVACY.md).

## Common fixes

- Android folder access: grant the requested all-files access in system settings.
- Windows cannot connect: allow FileInfra through Windows Firewall.
- macOS may warn that it cannot verify the developer because the app does not have an Apple-verified developer signature. After confirming the download is from this repository, open Terminal in the folder containing FileInfra.app and run `xattr -dr com.apple.quarantine FileInfra.app`, then open the app again.
- Linux cannot launch: check GTK and EGL/GLES libraries; use x64 compat for older glibc. AppImage still needs system libraries. Try `--appimage-extract-and-run` if FUSE is unavailable.

## Development

Build environments remain unchanged. See [development maintenance](DEVELOPMENT_MAINTENANCE.md) for verified build timings, cache retention and cleanup records.

Use Flutter **3.47.0** and Rust **1.99.1**. Apple builds need full Xcode and CocoaPods.

    flutter pub get
    flutter analyze
    flutter test --no-pub
    bash scripts/build_macos.sh x86_64
    bash scripts/build_ios.sh simulator

Build scripts also support macOS aarch64 and unsigned iOS device IPAs. Other targets: [native core](scripts/build_dufs.sh), [Linux](scripts/build_linux.sh), [Android Docker](scripts/docker_build_android.sh). Android releases require the existing keystore; FILEINFRA_UNSIGNED_RELEASE=1 explicitly disables signing.

Verification: [macOS](MACOS_VERIFICATION.md) · [iOS](IOS_VERIFICATION.md) · [change review](REVIEW_REPORT.md) · [4-hour stability](STABILITY_VERIFICATION.md) · [release checklist](RELEASE_CHECKLIST.md). CI builds all targets; releases wait for required checks. [Report bugs](https://github.com/zocs/FileInfra/issues).

MIT · Copyright © 2026–2027 Zachary Jiang. Thanks to the [dufs](https://github.com/sigoden/dufs) contributors.
