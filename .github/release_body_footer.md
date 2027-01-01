## 安装说明

- **Android**：[通用 APK]({download}/fileinfra-{version}-android-universal.apk) · [ARM64]({download}/fileinfra-{version}-android-arm64.apk) · [ARMv7]({download}/fileinfra-{version}-android-armv7.apk) · [x86_64]({download}/fileinfra-{version}-android-x86_64.apk)。不确定架构时选通用版，更新时保持相同的安装包类型。
- **Windows x64**：[EXE 安装包]({download}/fileinfra-{version}-windows-x64-setup.exe) · [便携 ZIP]({download}/fileinfra-{version}-windows-x64.zip)。仅支持 64 位 Windows。
- **Linux x64**：[AppImage]({download}/fileinfra-{version}-linux-x86_64.AppImage) · [DEB]({download}/fileinfra-{version}-linux-x86_64.deb) · [RPM]({download}/fileinfra-{version}-linux-x86_64.rpm) · [压缩包]({download}/fileinfra-{version}-linux-x86_64.tar.gz)。
- **Linux ARM64**：[AppImage]({download}/fileinfra-{version}-linux-aarch64.AppImage) · [DEB]({download}/fileinfra-{version}-linux-aarch64.deb) · [RPM]({download}/fileinfra-{version}-linux-aarch64.rpm) · [压缩包]({download}/fileinfra-{version}-linux-aarch64.tar.gz)。
- **Linux x64 兼容版**：[AppImage]({download}/fileinfra-{version}-compat-linux-x86_64.AppImage) · [DEB]({download}/fileinfra-{version}-compat-linux-x86_64.deb) · [压缩包]({download}/fileinfra-{version}-compat-linux-x86_64.tar.gz)。Ubuntu 18.04 等旧系统请选择此版本。
- **macOS**：[Apple 芯片 ZIP]({download}/FileInfra-{version}-macos-arm64.zip) · [Intel ZIP]({download}/FileInfra-{version}-macos-x64.zip)。解压后打开 FileInfra.app，需要 macOS 13 或更新版本。
- **iOS**：[未签名 ARM64 IPA]({download}/FileInfra-{version}-ios-arm64.ipa) · [开发应用 ZIP]({download}/FileInfra-{version}-ios-arm64.zip)。需要 iOS 15 或更新版本；请使用 [Sideloadly](https://sideloadly.io/) 或 [AltStore](https://altstore.io/) 签名并安装 IPA。
- **文件校验**：[checksums.txt]({download}/checksums.txt)。

macOS 版本尚未经过 Apple 签名验证，首次打开时可能提示无法验证开发者。确认安装包来自本仓库后，在终端进入 FileInfra.app 所在目录，执行 `xattr -dr com.apple.quarantine FileInfra.app`，然后重新打开应用。

iOS 版为实验性版本；模拟器前台服务已验证，真机和后台运行仍待验证。IPA 未签名，需要先签名再安装。

## Installation

- **Android:** [Universal APK]({download}/fileinfra-{version}-android-universal.apk) · [ARM64]({download}/fileinfra-{version}-android-arm64.apk) · [ARMv7]({download}/fileinfra-{version}-android-armv7.apk) · [x86_64]({download}/fileinfra-{version}-android-x86_64.apk). Choose universal if unsure, and keep the same package type when updating.
- **Windows x64:** [EXE installer]({download}/fileinfra-{version}-windows-x64-setup.exe) · [Portable ZIP]({download}/fileinfra-{version}-windows-x64.zip). Only 64-bit Windows is supported.
- **Linux x64:** [AppImage]({download}/fileinfra-{version}-linux-x86_64.AppImage) · [DEB]({download}/fileinfra-{version}-linux-x86_64.deb) · [RPM]({download}/fileinfra-{version}-linux-x86_64.rpm) · [Archive]({download}/fileinfra-{version}-linux-x86_64.tar.gz).
- **Linux ARM64:** [AppImage]({download}/fileinfra-{version}-linux-aarch64.AppImage) · [DEB]({download}/fileinfra-{version}-linux-aarch64.deb) · [RPM]({download}/fileinfra-{version}-linux-aarch64.rpm) · [Archive]({download}/fileinfra-{version}-linux-aarch64.tar.gz).
- **Linux x64 compat:** [AppImage]({download}/fileinfra-{version}-compat-linux-x86_64.AppImage) · [DEB]({download}/fileinfra-{version}-compat-linux-x86_64.deb) · [Archive]({download}/fileinfra-{version}-compat-linux-x86_64.tar.gz). Choose this version for older systems such as Ubuntu 18.04.
- **macOS:** [Apple Silicon ZIP]({download}/FileInfra-{version}-macos-arm64.zip) · [Intel ZIP]({download}/FileInfra-{version}-macos-x64.zip). Extract and open FileInfra.app; requires macOS 13 or later.
- **iOS:** [Unsigned ARM64 IPA]({download}/FileInfra-{version}-ios-arm64.ipa) · [Development app ZIP]({download}/FileInfra-{version}-ios-arm64.zip). Requires iOS 15 or later; sign and install the IPA using [Sideloadly](https://sideloadly.io/) or [AltStore](https://altstore.io/).
- **File verification:** [checksums.txt]({download}/checksums.txt).

The macOS version does not have an Apple-verified developer signature, so macOS may warn that it cannot verify the developer. If you downloaded the package from this repository, open Terminal in the folder containing FileInfra.app, run `xattr -dr com.apple.quarantine FileInfra.app`, then open the app again.

iOS remains experimental. Foreground server operation has been verified on the simulator; physical-device and background testing remain pending. The IPA is unsigned and requires signing before installation.
