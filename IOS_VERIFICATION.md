# iOS development verification

Originally developed and verified on the 0.5.14 candidate branch. PRs #2
and #1 integrated the code into main; it is included in published releases
from 0.5.14 onward. Current 0.5.17 verification and 2027-01-02 maintenance
follow-ups appear below.

## Implementation

- iOS statically links the existing Rust C ABI into Runner. Dart resolves
  `dufs_start`, `dufs_stop` and `dufs_is_running` from the running process.
  Child-process startup and its obsolete lifecycle state have been removed.
- Device and simulator libraries use separate SDKs and output directories.
  The core uses the existing pinned source and lockfile with TLS disabled,
  consistent with the application's HTTP-only listener. Binary outputs are
  ignored by Git. A full Xcode installation is required.
- CocoaPods integration and minimum iOS 15.0 match Flutter 3.47.0.
- macOS/iOS default to port 5010 with tools on 7010. A separate one-time iOS
  migration updates saved port 5000; other custom ports remain unchanged.
- Service log preparation, cancellation, stop and asynchronous verification
  use the existing FFI path shared with desktop platforms.

## Verified locally on 2026-12-16

Host: macOS 26.7.3 x86_64 under Reims-go, 16 GiB RAM, Xcode 26.6 Universal,
Flutter 3.47.0 and Rust 1.99.1 installed in an isolated toolchain directory.

- The original GUI built, installed and opened on iPhone 17 Pro/iOS 26.5
  simulator. The setup wizard rendered normally.
- The simulator static core built for x86_64; the device static core built
  for ARM64. Both expose all three FFI functions.
- The unsigned ARM64 device app built successfully (latest build: 26.4 MB). Its Runner
  executable is ARM64, targets iOS 15.0 and exports all three native functions.
- The actual simulator integration test passed authenticated HTTP GET, PUT,
  MOVE, COPY and DELETE; tools clipboard POST/GET; three service start/stop
  cycles; and immediate re-binding of the stopped listener's port.
- Native-core build tests cover device and both simulator targets, staticlib
  crate type, deployment version, SDK selection and output names.
- Unit tests cover missing static exports as a retryable error, cancellation
  before native startup, Apple platform defaults and persisted-port migration.
- Analysis passed with no issues. The full suite passed 173 tests with one
  platform-specific skip after the final log-fallback regression was added.
  The latest iOS lifecycle/support regression suite passed 12 tests, including
  an unavailable log path reaching native startup without `--log-file`.
- Six actual bilingual simulator screenshots passed their capture test and
  were visually checked. They show the current brand, file port 5010 and
  foreground-only iOS help. See `assets/screenshots/README.md`.

StoreKit purchase verification has a separate environment limitation, recorded
in `STOREKIT_SETUP.md`. The native StoreKit test passed on GitHub's Apple
runner, alongside all nine final CI jobs. No real payment or App Store
readiness is claimed.

The SDK download initially failed on this network. A temporary loopback-only
bridge fetched the official Flutter artifacts over certificate-verified TLS
1.2 in resumable chunks and checked the official MD5 where available. Flutter
then performed normal extraction. This workaround is not part of the app.

## Reproduce

Select full Xcode system-wide: an `objective_c` build hook does not preserve
the temporary developer-directory environment in every invocation.

```bash
sudo xcode-select --switch /path/to/Xcode.app/Contents/Developer
flutter pub get
bash scripts/build_ios.sh simulator
flutter test integration_test/ios_server_test.dart -d <simulator-udid>
bash scripts/build_ios.sh device
```

Native libraries are placed under `ios/Native/device` and
`ios/Native/simulator`. Xcode force-loads the matching static archive and keeps
the FFI exports. A simulator build uses the development host's architecture.
The device build produces an unsigned app and needs a signing identity and
provisioning profile before installation on an iPhone.

## Remaining checks

- Signed ARM64 iPhone installation and actual transfers from another LAN device.
- External Files providers and security-scoped folder access after relaunch.
- Background/screen-lock behavior: iOS may suspend the app and its server.
  No continuous background server capability is claimed.
- Physical-device memory/thermal performance and network permission handling.

The simulator verifies foreground native operation, not production readiness
or unrestricted iOS background execution.

## 0.5.17 verification on 2027-01-01

The local iPhone 17 Pro simulator (iOS 26.5, Xcode 26.6, Intel host)
passed integration_test/ios_server_test.dart: authenticated GET/PUT/MOVE/COPY/
DELETE, clipboard POST/GET, three start/stop cycles and immediate port rebind.
The integration simulator build completed with an Xcode build time of 33.8
seconds. The normal app was rebuilt in 31.1 seconds, installed and launched
on the same simulator; the Chinese setup screen rendered correctly.

scripts/build_ios.sh device now creates an unsigned ARM64 IPA via
scripts/package_ios.py, in addition to the development app ZIP. The packager
checks iPhoneOS metadata, the executable, unsigned input, Payload layout and
archive integrity, and preserves framework symlinks. Simulator apps are
rejected: they are tested locally and cannot substitute for a device IPA.

The v0.5.17 IPA is repackaged from the verified, published v0.5.17 device app;
it contains the same executable and has not been rebuilt from newer sources.
Sign and install it using [Sideloadly](https://sideloadly.io/) or
[AltStore](https://altstore.io/). Physical-device installation and background
operation remain pending.

When the system selects CommandLineTools, set full Xcode for the build. If
native hooks discard DEVELOPER_DIR, a PATH wrapper around /usr/bin/xcrun
that exports the full Xcode DEVELOPER_DIR also works without changing the
system selection. CocoaPods must be installed before building.

## Evidence retention after cleanup (2027-01-02)

The same verified packages are available on [GitHub](https://github.com/zocs/FileInfra/releases/tag/v0.5.17) and [Gitee](https://gitee.com/zocs/FileInfra/releases/tag/v0.5.17). Temporary package/extraction directories and obsolete local Xcode outputs were removed; historical paths above describe evidence locations at the time, not guaranteed current files. SDKs, dependencies and latest iOS 0.5.17+62 simulator app remain. Rebuild removed outputs as needed. See [maintenance](DEVELOPMENT_MAINTENANCE.md) and [cleanup receipt](verification/cache-cleanup-2027-01-02.json).
