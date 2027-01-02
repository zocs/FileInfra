# 会话交接（2027-01-02）

## 当前项目

- 0.5.17+62 已正式发布：两轮审查修复和版权署名已提交，分支 CI 9/9、标签 CI 10/10 成功；新增未签名 iOS IPA 后，22 个附件和 21 个程序包校验值已核验，原程序包哈希不变。F-Droid 配方固定到独立源码提交 061a737c06077870418837842d0f44b391e64c75。

- 工作目录：`/Users/zocs/Devs/FileInfra`，日常开发使用 `main`。
- 最新正式版本：[v0.5.17](https://github.com/zocs/FileInfra/releases/tag/v0.5.17)，`0.5.17+62`。
- v0.5.14、v0.5.15、v0.5.16、v0.5.17 均已发布。发布标签保持原提交，不删除或重建旧标签；下次修改应用需提高版本号和 build number。
- PR #1、#2 已合并。历史记录曾有 `/Users/zocs/Devs/FileInfra-ios` 工作树，分支 `work/ios-simulator`；当前 worktree list 未列出它，不应假定仍存在，使用前先检查状态并同步 `main`。
- 原发布 CI 已通过；新的 iOS 打包和 macOS 优化 CI 53142938364 的八项必需任务全部通过，macOS 缓存重跑也通过。发布证据见 verification/published-v0.5.17.json。

## 已完成与验证

- macOS 使用原生窗口按钮，修复文件选择、Keychain 与日志目录问题。macOS/iOS 默认端口为 5010，旧默认值仅迁移一次，保留其他自定义端口。
- iOS 改为静态链接 Rust FFI，模拟器前台文件传输、工具剪贴板、启停及端口释放通过。
- 关于页面已实现 StoreKit 消耗型赞助；Apple CI 实际验证三个商品和重复购买。GitHub macOS 包隐藏购买入口。正式 App Store 配置尚未完成，细节只放在开发文档。
- v0.5.15 新增工具页地址旁的浏览器按钮；v0.5.16 改为 24px 地球图标，保留“打开工具页”提示。使用实际地址和端口打开默认浏览器，失败时提示；复制地址和二维码行为保留。
- 最新本地分析无问题，195 项 Flutter 测试通过。地球图标相关按钮／布局测试 32 项通过。真实 macOS 浏览器唤起测试通过。
- [v0.5.16 标签 CI](https://github.com/zocs/FileInfra/actions/runs/50088132220) 10/10 成功，包括五项原生 macOS 测试、一项 StoreKit 测试和 Release。
- v0.5.17 已核验 22 个正式附件，大小与 GitHub SHA-256 一致，21 个程序包的 checksums.txt 检查通过。
- 原生稳定性测试实际运行 14,520.03 秒，485 次循环，0 失败，描述符各次采样为 7。测试范围和库来源见 [稳定性报告](STABILITY_VERIFICATION.md)。

## 文档与措辞约定

- 发布说明的安装包介绍直接链接到对应平台的实际附件；公共模板按 tag 和仓库自动生成 URL，保持中英文一致。

- v0.5.13–v0.5.16 的线上发布说明已修正；README、更新日志和公共模板已同步。最新文案提交为 `79c95fb`，本次交接文件另行提交。
- 发布正文先中文、后英文，简短列出新增／修复和使用变化；使用普通文字和列表，不加入 emoji。
- 不把测试报告、CI 过程、收款开通或商店配置状态塞进 README 和发布正文。必要安装说明使用简短附注。
- macOS 对外说明用“尚未经过 Apple 签名验证，首次打开时可能提示无法验证开发者”。确认来自本仓库后，在 FileInfra.app 所在目录执行 `xattr -dr com.apple.quarantine FileInfra.app`，再打开。
- 用户已否定之前采用的 Apple 审核术语和“ad-hoc 签名及 CI 校验”式状态表，不再沿用。
- 上线发布说明可以直接修正文案；不能为了修正文案移动发布标签或替换已验证的代码版本。

## 下一步

- 0.5.17 发布任务完成；下一次应用修改提高 patch 版本与 build number，不移动已有发布标签。
- iOS 真机安装、外部 Files 权限重启后保留、切后台／锁屏仍待验证。
- 原生 Apple Silicon 设备运行、Mac App Store 沙盒目录访问仍待验证。
- 正式 App Store 商品、协议、签名和 Sandbox/TestFlight 测试见 [StoreKit 配置](STOREKIT_SETUP.md)。
- F-Droid 只准备配方，暂未提交上架；v0.5.17 本地预检为 32 PASS、1 WARN、0 FAIL。

## 本地环境与证据

本次使用临时 Flutter、Node、JDK/Gradle 和 Python/CMake 工具完成验证；以下保留历史环境记录，旧工具路径需使用前确认。

- macOS x86_64，完整 Xcode 位于 `/Users/zocs/Downloads/Xcode.app`。本次临时 Flutter 3.47.0 位于 /tmp/fileinfra-repair-flutter/flutter；Node 22.24.0 位于 /tmp/node-v22.24.0-darwin-x64。
- Node 位于 `/Users/zocs/.local/share/node-v22.24.0-darwin-x64/bin`；浏览器测试可设置 `FILEINFRA_CHROMIUM=/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge`。
- Apple Rust 工具链独立目录：`RUSTUP_HOME=/Users/zocs/.local/share/fileinfra-ios-rustup`，`CARGO_HOME=/Users/zocs/.local/share/fileinfra-ios-cargo`。
- CocoaPods 使用用户 Ruby；当前命令路径为 /Users/zocs/.gem/ruby/2.6.0/bin，设置 RUBYOPT=-rlogger。旧 TLS 文件路径只属历史环境，使用前确认存在；不关闭证书验证。
- `gh` 曾出现 EOF，可用 `GODEBUG=tlsmlkem=0,http2client=0` 重试。CI 网络故障先看实际错误，再重跑失败任务。
- 本地日志／安装包位于忽略的 `build/`；长期证据见 [发布清单](RELEASE_CHECKLIST.md)、[代码审查](REVIEW_REPORT.md)、[iOS 验证](IOS_VERIFICATION.md) 和 `verification/published-v0.5.17.json`。
- 远端已有两项独立 inout 签名工作流提交 `93f3431`、`95c6d54`，已保留；本会话未修改或发布这些独立产物。

## iOS IPA 与 macOS 构建优化（2027-01-01）

- 构建改进提交 a9d985f 已推送 main；CI：https://github.com/zocs/FileInfra/actions/runs/53142938364。
- v0.5.17 新增未签名 ARM64 IPA，由原已验证的设备 ZIP 重新封装，二进制内容不变。发布说明提供 IPA 直链及 Sideloadly/AltStore 签名安装说明；勿再笼统写无法安装。原标签保持不变。
- 本地 iPhone 17 Pro/iOS 26.5 集成测试再次通过，包括认证文件操作、剪贴板、三次启停和端口立即重绑定；正常应用也已编译、安装、启动并检查中文引导界面。
- macOS 合并两个架构作业，复用一次 universal Flutter 构建，保留逐架构 Rust 核心与签名/权限/ZIP 检查；六项原生测试合并为一次 Debug 构建，Release 窗口和 FFI 检查保留。新增工具链感知的编译产物缓存。
- 本地相关 26 项测试通过；脚本全集 46 项（5 项环境条件跳过），包装全集 35 项（17 项平台条件跳过）通过。
- 最新本地 CocoaPods 位于 /Users/zocs/.gem/ruby/2.6.0/bin，运行时 RUBYOPT=-rlogger；原 Podfile.lock 已恢复，未提交工具版本变化。完整 Xcode 的 xcrun 环境 wrapper 位于 /tmp/fileinfra-xcode-bin。

- 优化 CI 两轮已完成：首次八项必需任务全通过，macOS 同源码缓存重跑也全通过。两轮均实际执行六项原生测试；三个缓存命中已从日志确认。
- macOS 完整作业从 57 分 22 秒降到首次 44 分 51 秒、缓存重跑 35 分 20 秒；两架构打包从 18 分 30 秒降到缓存 11 分 15 秒。剩余最长日志等待在 ibtool/MainMenu.xib 调用之后（982 秒），不宣称缓存消除所有 Xcode 构建步骤。
- 验证证据已更新 verification/published-v0.5.17.json，并新增 verification/macos-build-2027-01-01.json；正式标签及原程序包未替换。

## Gitee 与缓存维护（2027-01-02）

- Gitee remote：https://gitee.com/zocs/FileInfra.git；v0.5.17 Release ID 1558891，全部 22 个附件下载大小/哈希与原发布一致，44 个双语直链已核验，无 emoji。API 令牌保存在 macOS 钥匙串，不写入仓库或日志。
- 本机清理 2.88 GiB，Linux 宿主机约 1.35 GiB；保留 SDK、通用依赖缓存、Pods、最新 iOS 模拟器 0.5.17+62。旧 build/macos、测试缓存和临时发布副本已删除，下次需要重新生成/下载。
- 原 Windows VM win10-2026-11-7 与克隆 win10-digitalvista-test-20270101 已检查，未发现 FileInfra/DufsHub 缓存，未删除其他项目；原 VM 恢复关闭，克隆保持运行。
- 日志/收据归档：/Users/zocs/.local/share/fileinfra-verification/2027-01-02-cleanup。仓库收据见 verification/gitee-v0.5.17.json 和 verification/cache-cleanup-2027-01-02.json。
- 历史 build/、/tmp/ 路径只代表当时位置，删除的程序包从正式 Release 重新下载；清理未重新运行应用测试/编译。
- 构建方式保持现状，不新增 Docker 迁移。软著仅讨论了准备方向，尚未提交申请；Gitee 发布不等于软著登记。
