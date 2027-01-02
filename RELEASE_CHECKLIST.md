# Release Checklist — FileInfra

## v0.5.17 正式发布（2027-01-01）

- 版本为 0.5.17+62，发布标签固定到 7405197d97b30378822b94d6c3941c5897e0fbd6，旧标签保持不变。
- [分支 CI](https://github.com/zocs/FileInfra/actions/runs/53124929502) 9/9 成功；[标签 CI](https://github.com/zocs/FileInfra/actions/runs/53129539421) 10/10 成功，包括自动 Release。
- [正式发布](https://github.com/zocs/FileInfra/releases/tag/v0.5.17) 已完成，发布时间为 2027-01-01 20:03:39 Asia/Shanghai。
- 新增未签名 iOS IPA 后，已核验全部 22 个附件，大小与 GitHub SHA-256 均匹配；checksums.txt 的 21 个程序包条目全部通过，原程序包哈希不变。
- 中英文安装包清单均提供直接下载链接，22 个唯一链接与实际附件逐一匹配；后续发布模板同步，覆盖未来版本的工作流回归通过。
- Android 四种 APK 的版本与 ABI 正确，全部通过实际 APK 签名验证并保持原证书；macOS 两种包版本、架构和签名正确，Intel 核心实际 GET/PUT/MOVE/COPY 与三次重启通过。
- iOS ARM64 ZIP/未签名 IPA 版本和三个 FFI 导出正确，发布说明提供 Sideloadly/AltStore 签名安装指引；Windows ZIP 包含三个 VC++ 运行库和 x64 程序，Linux 压缩包的核心架构正确。
- 本地分析与 195 项 Flutter 测试通过（含实际浏览器）；Python 打包回归通过，四项真实 Gradle 测试覆盖十一种调用并通过。F-Droid 预检 32 PASS、1 WARN、0 FAIL，未提交上架。
- 详细结果见 verification/published-v0.5.17.json。iOS 真机／后台、Apple Silicon 原生执行及正式 App Store 配置仍属独立验证范围。

## v0.5.16 发布记录（2026-12-18）

- 工具页打开按钮改为 24px 地球图标，保留打开提示和默认浏览器行为。
- 静态分析无问题，179 项本地测试通过；[标签 CI](https://github.com/zocs/FileInfra/actions/runs/50088132220) 10/10 成功。
- [正式发布](https://github.com/zocs/FileInfra/releases/tag/v0.5.16) 已完成；21 个附件的大小和服务器 SHA-256 匹配，20 个安装包校验通过。
- 0.5.14、0.5.15、0.5.16 的发布说明已改为自然的中英文安装指引，公共模板同步更新。
- 发布标签保持原提交不变，后续仅修改发布说明和状态记录。

### 发布文案整理（2026-12-18）

- v0.5.13–v0.5.16 的 GitHub 发布说明已更新并核对；v0.5.13 保留中英文分段、简短更新条目及安装／校验附注。
- README 和公共发布模板不再列收款开通、购买入口隐藏等开发配置状态。
- macOS 使用“尚未经过 Apple 签名验证”的说明，并给出首次打开提示的处理方法。
- 只修改文档与线上说明，发布标签、附件和原始发布时间保持不变。


## v0.5.15 准备记录（2026-12-17）

工具页地址旁新增外部浏览器按钮；版本 0.5.15+60，静态分析无问题，
179 项本地测试成功。五项新回归覆盖实际端口、IPv6、浏览器失败及缺少地址，
现有小屏幕／无障碍／对比度检查通过。F-Droid 预检 28 PASS、1 WARN、0 FAIL。
参见 verification/open-tools-0.5.15.md。

v0.5.15 已于 2026-12-17 04:39:31 Asia/Shanghai 正式发布。
[标签 CI 49886489945](https://github.com/zocs/FileInfra/actions/runs/49886489945)
10/10 成功，五项 macOS 原生测试和一项 StoreKit 重复购买测试通过。
已下载全部 21 个附件，大小与服务器 SHA-256 一致；20 个安装包平铺校验通过。
真实 macOS 应用按钮唤起浏览器测试通过，正式 macOS／iOS 包版本为 0.5.15+60。

每次发版先验证分支和产物，再合并并创建新的发布 tag。已发布 tag 不移动；发布后发现缺陷时提高 patch 版本和 build number。

## 1. 版本号同步

版本号: `X.Y.Z`，独立且递增的 build number: `+N`。

- [ ] `pubspec.yaml` → `version: X.Y.Z+N`
- [ ] `appVersion` 继续从 `PackageInfo.fromPlatform()` 自动读取
- [ ] NSIS 必须通过 `/DAPP_VERSION` 传入 pubspec 版本；缺少参数时明确报错，避免手工默认值漂移
- [ ] `.fdroid.yml` 的构建/当前版本与 pubspec 一致，Flutter 和 Rust 与 CI 固定版本一致
- [ ] 英文、中文 fastlane `changelogs/N.txt` 内容正确；构建使用 pubspec 默认版本，无重复 build-name/build-number
- [ ] dufs 固定到公开可获取、已测试的完整提交 SHA；上游已合并，FileInfra FFI shim 与该来源一致

## 2. CI / 构建

- [ ] `flutter analyze` 与完整 `flutter test --no-pub --reporter expanded` 通过；浏览器测试需 `npm ci --prefix test/browser` 和 Chromium
- [ ] Python 回归通过：`python3 -m unittest discover -s scripts/tests -p '*_test.py' -v` 和对应 `test/` 打包测试
- [ ] Android 原生测试通过；明确无签名路径生成未签名 APK，正常发布路径使用原有证书
- [ ] dufs 默认/无 TLS tests、Clippy、format、旧 WebView ES2017 gate 和实际 FFI 启停通过
- [ ] workflow 语法与 shell 检查通过
- [ ] 推送验证分支并真实运行 `gh workflow run build.yml --ref <branch> -f note="<用途>"`；必需平台任务全部通过，记录 run URL 与 SHA
- [ ] Windows ZIP 启动并从包内加载三个 VC++ DLL；Linux 包依赖/归属正确；macOS 符号链接、目标架构、签名及 ZIP 解压校验通过
- [ ] Android 所有发布 ABI 包含核心，API 24 linker、无 packed relocations、4 KB 对齐保持现有约束；16 KB 设备另列实测状态
- [ ] 实机验证与 CI 检查分别记录，不把编译或模拟测试当成设备验证

## 3. 文档

- [ ] `CHANGELOG.md` 已添加 X.Y.Z 版本条目
- [ ] 本次 `.github/release_notes/vX.Y.Z.md` 已整理完成，供发布 workflow 使用；保留平台默认端口及旧配置迁移说明
- [ ] `README.md` / `README_zh.md` 截图/功能描述是否需要更新
- [ ] `ROADMAP.md` 当前状态与实际 release 节奏一致
- [ ] `PRIVACY.md`、fastlane 描述、发布说明与实际联网/权限/存储行为一致
- [ ] `docs/` 的当前交接与历史报告追加真实跟进状态；历史证据保持可追溯
- [ ] 公开说明简洁，技术变更放在 CHANGELOG；兼容性、Windows x86 缺口、macOS ad-hoc/尚未经过 Apple 签名验证及 iOS 实验性状态准确

## 4. Git

- [ ] 所有授权变更已提交；不包含机器本地 `.claude/`、二进制或凭据
- [ ] 验证提交祖先关系和远端状态，合并已验证的分支；保留已有工作与上游历史
- [ ] 确认 `vX.Y.Z` 不存在，创建新的 tag；仅推送本次 tag：`git push origin vX.Y.Z`
- [ ] 禁止为修复发布产物删除/重建旧 tag；需要改代码时发布下一个 patch

## 5. Release

- [ ] CI 构建全部通过
- [ ] GitHub Release 已创建（自动由 CI 触发）
- [ ] Release assets 完整（四种 APK、Windows ZIP/NSIS、Linux 正常/compat 包、macOS arm64/x64 ZIP、实验性 iOS 未签名 IPA/开发 ZIP 及 checksums.txt）
- [ ] iOS IPA 为设备构建，Payload 结构、版本、架构、原生符号和未签名状态已验证；提供 Sideloadly/AltStore 签名安装说明，模拟器与真机验证分别记录
- [ ] 下载实际产物并核对 SHA-256、版本、架构和签名；校验文件使用平铺下载文件名
- [ ] F-Droid 配方固定到公开可达且包含当前版本/无签名支持的源码提交；用预先存在的稳定提交避免自引用占位 SHA

## 6. 发布后

- [ ] `python3 scripts/fdroid_prep_check.py` 通过；记录其局限，F-Droid builder 和上架策略尚需外部验证
- [ ] F-Droid 上架仍推迟；仅在收到明确提交要求后创建 fdroiddata MR
- [ ] 测试安装：Android 升级安装、Windows 覆盖安装
- [ ] 若本次用户要求 LAN 交付，按指定平台打 ZIP、附校验值和架构说明，上传指定 FileInfra 服务并核对远端长度/哈希
- [ ] 发布、上传与后续审查修复结果写回所有当前文档；如有未完成项，记录具体原因与下一步

## v0.5.14 准备记录（2026-12-16）

最新正式版本仍为 v0.5.13；本次 PR #1、#2 已合并到 main，尚未发布新 tag。

断网恢复后继续正式发布：此前最终代码 CI 9/9 成功，当前提交仅更新发布文档。
本次将创建新的 v0.5.14 标签并运行完整标签 CI，成功后核对正式附件。

| 检查 | 实际状态 |
|---|---|
| 发布候选 | `0.5.14+59`，已合并 PR #1、#2，main 包含验证后的 Apple 开发改动 |
| 发布 CI | [49627841885](https://github.com/zocs/FileInfra/actions/runs/49627841885)，原始运行 8 项成功、最小化测试超时；修正后的 [49639531519](https://github.com/zocs/FileInfra/actions/runs/49639531519) 必需 9/9 成功 |
| 草稿附件 | 已下载并上传最终 CI 的 20 个包及 checksums.txt；21 个附件的 GitHub SHA-256 与本地一致，包含 ARM64 macOS 与静态 FFI iOS 包 |
| 下载的 Intel macOS 包 | 签名、架构、真实窗口启动、认证 GET/PUT/MOVE/COPY 与三次重启通过 |
| iOS 开发 | PR #2 已合并；静态 FFI、模拟器前台传输、无签名 ARM64 app 构建通过，最新可交互模拟器应用已安装启动 |
| 开发回归 | 静态分析无问题；173 Flutter 测试成功，1 跳过；28 Python 测试成功，1 跳过 |
| 文档与展示 | 中英文 README 重写；六张实际模拟器截图及 iOS metadata；变更代码审查报告和 ROADMAP 更新 |
| 内购 | 本机 StoreKitTest 阻塞；GitHub Apple runner 实际执行 1 项、0 失败，三个商品和重复购买通过；正式商品、签名与 Sandbox/TestFlight 待验证 |
| 最终 Apple 开发 CI | [49653061873](https://github.com/zocs/FileInfra/actions/runs/49653061873) 必需 9/9 成功，五项 macOS 原生权限／窗口测试通过 |
| 持续稳定性 | 实际 14,520.03 秒，485 次循环，0 失败，描述符始终为 7；见 STABILITY_VERIFICATION.md |

### v0.5.14 正式发布（2026-12-17）

- 标签 v0.5.14 固定到 7776e79421145444d0215f9935cd05c18ee2b520，未移动或重建。
- [标签 CI 49724414004](https://github.com/zocs/FileInfra/actions/runs/49724414004) 第二次运行 10/10 成功，包括自动 Release；首次失败仅为下载 dufs 时无法解析 github.com，重跑后通过。
- 五项 macOS 原生窗口／权限测试、StoreKit 三个商品及重复购买测试实际通过。
- [正式 Release](https://github.com/zocs/FileInfra/releases/tag/v0.5.14) 发布时间为 2026-12-17 02:48:09 Asia/Shanghai（UTC 2026-12-16 18:48:09）。
- 已下载全部 21 个附件（20 个平台包及 checksums.txt）；大小与 GitHub SHA-256 全部一致，平铺校验文件检查全部通过。
- 正式 macOS 两架构 ZIP 解压后签名与原生核心架构检查通过；Intel 核心另验证实际认证传输和三次重启。iOS ARM64 包包含三个静态 FFI 导出，最低 iOS 15。
- iOS 真机／后台、原生 Apple Silicon 执行与正式 App Store 商品／签名／Sandbox/TestFlight 仍待验证。

## v0.5.13 执行记录（2026-11-09）

以下是本次实际结果，上方仍作为以后发版的通用模板。

| 检查 | 实际结果 |
|---|---|
| 版本与 tag | 项目 `0.5.13+58`；新标签 `v0.5.13` 指向已验证的 `7da4eee090ac2bfa9dfd4a38cceb440b2428289a`，未移动旧 tag |
| 审查与上游 | 完整维护源码两轮 151/151、154/154，后续变更另行复核；dufs main 合并上游 `ec4ea01`，固定最终公开源码 `8e8cce6` |
| CI | [分支 CI](https://github.com/zocs/FileInfra/actions/runs/42529814093) 必需 9/9；[标签 CI](https://github.com/zocs/FileInfra/actions/runs/42531076830) 含自动 Release 10/10 |
| 回归 | Flutter 151、Android 原生 22、脚本 28、Python 打包 32；dufs 默认/无 TLS 本地 395/388，最终三系统 CI 均通过 |
| 实际运行 | Windows 便携 GUI/三个包内 VC++ DLL/FFI；macOS ARM64 与 Rosetta Intel FFI；Linux x64/ARM64 FFI；干净 Ubuntu 18.04 apt 安装实际 deb 后验证 deb/AppImage 窗口和持续运行 |
| 发布 | [正式 Release](https://github.com/zocs/FileInfra/releases/tag/v0.5.13) 于 06:48 发布，21 个附件齐全；校验文件与全部附件名及 GitHub SHA-256 一致 |
| 下载验证 | 实际下载 Windows x64 ZIP、Linux x64 compat AppImage/deb、Android arm64；核对大小/哈希/架构、原签名、API 24/核心 4 KB 对齐与 deb 依赖，下载的 compat 核心另跑 HTTP 操作和三次重启 |
| Android 版本码 | 实际四 APK 为 universal 58、armv7 1058、arm64 2058、x86_64 4058，同类型分别比旧版加 1；所有新 APK 均为原证书 `e4db9054…aed6a`。更新时保持相同 APK 类型，F-Droid 配方使用基础/universal 58 |
| F-Droid | 固定公开且含无签名支持的 `f206653`；预检 23 PASS / 3 WARN / 0 FAIL；未运行完整 builder 或提交上架 |
| LAN 交付 | ZIP 与校验文件 HTTP 201；57,186,666 字节，远端完整回读 SHA-256 一致，07:01 完成，早于 07:15；具体地址和收据保留在本地 `docs/` |

交付 ZIP SHA-256：`9cd6c8fdd79970d822b86ef639476fb553410fd6e90d8e61f4e1fab1f9ced02f`。

Windows 32 位 x86 Flutter GUI 不受 SDK 支持，未提供此包。Android 16 KB 页设备、实际升级安装、Linux 实体桌面与 macOS 真机仍需另行验证；macOS 未做 Apple 签名验证，iOS 仅实验性无签名产物。这些范围没有以源码审查或 CI 编译替代实测。

## v0.5.17 iOS packaging follow-up (2027-01-01)

- Original release/tag CI passed 10/10. Tag remains 7405197d97b30378822b94d6c3941c5897e0fbd6.
- Added unsigned ARM64 IPA, repackaged from the original verified device ZIP;
  executable contents are unchanged. Existing platform packages are retained.
- All 22 live attachments, 21 program checksums and 44 bilingual direct links
  are verified. Release text has no emoji and links Sideloadly/AltStore for signing.
- Local iPhone 17 Pro/iOS 26.5 foreground integration, three starts/stops and
  immediate port rebind passed. The normal simulator app built, installed,
  launched and displayed its Chinese setup screen.
- Build/packaging CI 53142938364 passed all eight required jobs; a macOS-only
  cache rerun also passed. Release is skipped for main workflow_dispatch.
- Physical iPhone installation/background operation and native Apple Silicon
  execution remain outside these checks. See the published verification receipt.

## Gitee publication and cleanup (2027-01-02)

[Gitee v0.5.17](https://gitee.com/zocs/FileInfra/releases/tag/v0.5.17), Release ID 1558891, contains 22 attachments. All downloads match original sizes/SHA-256; 44 bilingual links point to Gitee attachments, with no emoji. Main and the immutable tag matched GitHub at publication. Keychain credentials were used and excluded from evidence.

Obsolete local/Linux-host outputs and temporary package copies were removed after verification. SDK/dependency caches, Pods and latest iOS simulator app remain. Windows VMs were inspected without finding matching project caches. See [Gitee receipt](verification/gitee-v0.5.17.json), [cleanup receipt](verification/cache-cleanup-2027-01-02.json) and [maintenance](DEVELOPMENT_MAINTENANCE.md).
