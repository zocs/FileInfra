## 安装说明

- **Android**：不确定设备架构时，下载 universal APK。更新时请选择与之前相同的安装包类型。
- **Windows**：下载 EXE 安装包，或解压 ZIP 直接运行。仅支持 64 位 Windows。
- **Linux**：可选 AppImage、DEB 或压缩包。Ubuntu 18.04 等旧系统请选择文件名带 compat 的版本。
- **macOS**：苹果芯片选 arm64，Intel 芯片选 x64，解压后打开 FileInfra.app。需要 macOS 13 或更新版本。
- **iOS**：目前只提供开发用的应用包，不能像 IPA 一样直接安装到 iPhone。

macOS 版本尚未经过 Apple 签名验证，首次打开时可能提示无法验证开发者。确认安装包来自本仓库后，在终端进入 FileInfra.app 所在目录，执行 `xattr -dr com.apple.quarantine FileInfra.app`，然后重新打开应用。

iOS 版目前仅供开发测试，尚不能直接安装到 iPhone。

## Installation

- **Android:** choose the universal APK if you are unsure of your device architecture. Keep the same package type when updating.
- **Windows:** use the EXE installer or extract the ZIP and run the app. Only 64-bit Windows is supported.
- **Linux:** choose AppImage, DEB or an archive. For older systems such as Ubuntu 18.04, choose a file with compat in its name.
- **macOS:** choose arm64 for Apple Silicon or x64 for Intel, then extract and open FileInfra.app. Requires macOS 13 or later.
- **iOS:** the download is a development app bundle. It cannot be installed directly on an iPhone like an IPA.

The macOS version does not have an Apple-verified developer signature, so macOS may warn that it cannot verify the developer. If you downloaded the package from this repository, open Terminal in the folder containing FileInfra.app, run `xattr -dr com.apple.quarantine FileInfra.app`, then open the app again.

The iOS version is currently for development testing and cannot be installed directly on an iPhone.
