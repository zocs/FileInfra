# Stability verification — 2026-12-16

The native-core endurance run passed after **14,520.03 seconds (4 hours
2 minutes)**, with **485 cycles and zero failures**. The process exited
normally and the private loopback listener is closed.

Each cycle starts the core, verifies an authenticated 256 KiB download, checks
unauthenticated access returns 401, uploads/reads/deletes a fixture, stops
the core and checks listener release. Cycles begin about 30 seconds apart.
This covers repeated lifecycle operations over four hours; it is not four
hours of uninterrupted transfer or an entire GUI soak.

- Open file descriptors: **7 in every sample**.
- Sampled resident memory: **14,244–27,876 KiB**; last sample **16,372 KiB**,
  below the first sample. No sustained growth observed.
- Files are generated fixtures in a temporary directory, on private loopback.
  No system service or user document is used.
- Raw report: [native-endurance-2026-12-16.json](verification/native-endurance-2026-12-16.json).

The long run used the local release-candidate library, SHA-256
73923962a057a8bba76b15ca844ad1703dce6e70d592c9650ec3ec39196078a3.
The final app uses the same pinned dufs source and FFI shim, but its rebuilt
library has SHA-256
6486c51e0f8b9a11ea885136a1e2546f20ef865fe0a36abde932e2ac581f7978.
The final library passed separate transfers/restarts, a 128 MiB full-file
hash, HEAD, Unicode/empty files, 64 range downloads with eight clients,
invalid-range rejection and ten stops during active downloads.

## Final change validation

- [Final CI](https://github.com/zocs/FileInfra/actions/runs/49653061873): all
  nine required jobs passed. Five native macOS capability tests and one
  StoreKit test passed, including three consumables and a repeat purchase.
  No account was charged.
- Flutter analysis: no issues; **173 local tests passed, one platform skip**.
- Python script suite: **28 tests successful, one platform skip**.
- Actual iOS simulator: authenticated file operations, clipboard, three
  restarts and stopped-port rebind passed. Six bilingual screenshots captured
  and inspected.
- Latest macOS ZIP and unsigned ARM64 iOS app built. macOS architecture,
  signatures, framework symlinks, ZIP extraction, GUI startup and native
  transfers passed; iOS static exports and iOS 15 minimum checked.
- Twenty final CI packages plus checksums prepared in the draft release;
  all twenty-one server SHA-256 values match the downloaded files.

The draft subsequently became the [published v0.5.14 release](https://github.com/zocs/FileInfra/releases/tag/v0.5.14)
on 2026-12-17 Asia/Shanghai. Tag CI passed all ten jobs after a DNS retry;
all twenty-one published attachments were downloaded and verified separately.

## 中文

持续验证实际运行四小时两分钟，485 次启停／认证读写／删除／端口释放循环
全部通过。文件描述符各次采样均为 7，末次内存低于首次，未观察到资源持续
增长。最新包另通过大文件、并发 Range 下载及传输中停止测试。

这项验证覆盖原生核心循环，不等同于四小时 GUI 或真机连续传输。iOS 真机、
外部 Files 权限、后台／锁屏、原生 Apple Silicon 执行及正式 App Store
商品／签名／Sandbox/TestFlight 仍需验证。内购本地配置已在 Apple CI 通过。

## Evidence retention (2027-01-02)

The four-hour result remains the historical 2026-12-16 run; Gitee publication and cache cleanup do not constitute a new endurance run. Versioned [raw evidence](verification/native-endurance-2026-12-16.json) remains; temporary binary copies may need downloading again. See [maintenance](DEVELOPMENT_MAINTENANCE.md).
