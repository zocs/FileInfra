## 安装说明

- **Android**：不确定设备架构时，下载 universal APK。更新时请选择与之前相同的安装包类型。
- **Windows**：下载 EXE 安装包，或解压 ZIP 直接运行。仅支持 64 位 Windows。
- **Linux**：可选 AppImage、DEB 或压缩包。Ubuntu 18.04 等旧系统请选择文件名带 compat 的版本。
- **macOS**：苹果芯片选 arm64，Intel 芯片选 x64，解压后打开 FileInfra.app。需要 macOS 13 或更新版本。
- **iOS**：目前只提供开发用的应用包，不能像 IPA 一样直接安装到 iPhone。

macOS 下载包尚未通过 Apple 的公证，首次打开可能被系统拦截。确认下载来自本仓库后，可在终端执行 `xattr -cr FileInfra.app`，再打开应用。Intel 版已在本地环境测试；苹果芯片版还没有在对应设备上测试。

iOS 已在模拟器里测试前台文件传输，真机安装和切到后台后的表现还需要测试。“请我喝杯咖啡”的正式收款也尚未开通，GitHub 下载的 macOS 版不会显示购买入口。

## Installation

- **Android:** choose the universal APK if you are unsure of your device architecture. Keep the same package type when updating.
- **Windows:** use the EXE installer or extract the ZIP and run the app. Only 64-bit Windows is supported.
- **Linux:** choose AppImage, DEB or an archive. For older systems such as Ubuntu 18.04, choose a file with compat in its name.
- **macOS:** choose arm64 for Apple Silicon or x64 for Intel, then extract and open FileInfra.app. Requires macOS 13 or later.
- **iOS:** the download is a development app bundle. It cannot be installed directly on an iPhone like an IPA.

Apple has not notarized the macOS download, so it may be blocked on first launch. If you downloaded it from this repository, run `xattr -cr FileInfra.app` in Terminal and open it again. The Intel version has been tested locally; the Apple Silicon version still needs testing on an Apple Silicon device.

iOS foreground transfers have been tested in the simulator. Installation on an iPhone and behavior after switching apps still need testing. Coffee purchases are not yet available for real payments, and the macOS download from GitHub hides the purchase button.
