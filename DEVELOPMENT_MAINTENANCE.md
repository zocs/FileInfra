# 开发维护记录

更新日期：2027-01-02。当前应用版本为 0.5.17+62；本次为构建、分发和缓存维护，原发布标签/程序包不变。

## 分发和构建

[GitHub v0.5.17](https://github.com/zocs/FileInfra/releases/tag/v0.5.17) 与 [Gitee v0.5.17](https://gitee.com/zocs/FileInfra/releases/tag/v0.5.17) 均提供 21 个程序包及 checksums.txt。Gitee 22 个附件实际下载核验大小/SHA-256；44 个双语链接指向对应 Gitee 附件，无 emoji。未签名 iOS IPA 使用 Sideloadly/AltStore 签名安装，真机和后台行为仍待验证。

macOS 复用一次 universal 构建，分别打包两种架构；六项原生测试合并一次 Debug 构建，Release 签名/权限/ZIP/Intel FFI/窗口检查保留。完整 CI 和缓存重跑通过，整项作业耗时从 57:22 降至首次 44:51、缓存 35:20；见 [性能记录](PERFORMANCE.md)。构建环境保持现状，未新增 Docker 迁移。

## 清理结果

| 环境 | 内容 | 已删除分配空间 |
|---|---|---:|
| 本机 macOS | 旧 macOS 构建、测试缓存、旧 DerivedData、重复发布包、解压副本及工具安装压缩包 | 2.88 GiB |
| Linux 宿主机 | FileInfra/DufsHub 旧构建、项目 Gradle 状态和历史发布临时副本 | 约 1.35 GiB |
| 原 Windows VM/运行中克隆 | 项目名、旧名及常见构建/临时目录检查，未发现对应缓存 | 0 |

本机结束时可用空间约 16 GiB；空闲空间受并发进程影响，不用其差值代替已删除文件大小。Windows 检查针对项目/常见位置，未扫描每个系统文件；其他项目数据未删除。原 VM 已恢复关闭，克隆保持运行。

保留 Flutter/Rust/Node/JDK/Gradle 工具链、依赖缓存、Pods、原生核心、最新 iOS 0.5.17+62 模拟器应用及源码/证据。清理未重新运行编译或测试。下次 macOS 和测试构建需要重新生成已删除输出。

## 证据与复现

- [Gitee 收据](verification/gitee-v0.5.17.json)
- [清理收据](verification/cache-cleanup-2027-01-02.json)
- [GitHub 收据](verification/published-v0.5.17.json)
- 本机日志归档：/Users/zocs/.local/share/fileinfra-verification/2027-01-02-cleanup。

历史 build/ 和 /tmp/ 路径是当时位置，部分程序包已清理；从 Release 重新下载并验证 checksums.txt。仍保留的临时工具位于 /tmp/fileinfra-repair-flutter/flutter、/tmp/node-v22.24.0-darwin-x64、/tmp/fileinfra-review-venv 和 /tmp/fileinfra-gradle-review，使用前检查路径。

需要重新构建时，运行 flutter pub get、flutter test --no-pub、bash scripts/build_macos.sh x86_64 和 bash scripts/verify_macos_native.sh。Apple 构建需要完整 Xcode/CocoaPods。跨架构打包先构建 aarch64，再明确设置 FILEINFRA_MACOS_REUSE_FLUTTER_BUILD=1 打包 x86_64；默认调用仍会构建 Flutter。

日常清理按项目、版本及用途定位目录，保留有效依赖和增量缓存，不整体清理用户目录或其他项目。

