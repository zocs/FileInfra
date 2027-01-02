# Local macOS verification

Verification dates: 2026-12-12 and 2026-12-15/16. Host: Intel x86_64,
macOS 26.7.3 (25G342), running through Reims-go on Windows.
Repository baseline: d5bb4de, FileInfra 0.5.13+58.
Release candidate: 0.5.14+59 on release/v0.5.14.
Source preparation commit: 30d759b866c56383ce010ac5fdeda7ec84a4d0a7.

The current source builds and packages locally using Xcode 26.6 Universal
(17F113), Flutter 3.47.0, portable Ruby 3.4.5 and CocoaPods 1.17.0.
The release-candidate Intel package is build/macos/output/FileInfra-0.5.14-macos-x64.zip.
Its native signature/ZIP round-trip, window startup and HTTP transfer/restart
checks passed locally with version 0.5.14. Release-candidate ZIP SHA-256:

    503cbf0acae9b7b5e6957f266fa31ebdf2233819706a63f34b8fa3c58ce00375
The packaging script checks every Mach-O slice, framework symlink and native
signature, including after extracting the finished ZIP.

## macOS fixes

- The app uses the native title bar and traffic lights. The custom buttons are
  limited to Windows and Linux; native close events use the existing close flow.
- Apple dependency integration uses CocoaPods. The macOS Podfile, lockfile,
  workspace and Xcode build phases link all native plugins. Several current
  plugins do not support Swift Package Manager.
- Both signing configurations include the user-selected read/write capability.
  file_picker checks this entitlement even for an unsandboxed application.
- Ad-hoc macOS builds use the login Keychain for secure credential storage.
  The plugin's default Data Protection Keychain requires developer signing.
- Startup creates the app cache directory before opening the log file. A real
  Start Service attempt failed because path_provider returned a cache path
  whose directory did not exist; the native logger cannot create its parent.
  A regression test uses a missing nested cache directory.
- Linux-only packaging tests skip on macOS, path comparisons resolve filesystem
  aliases, port blockers match the service's wildcard listener, and browser
  copy tests use the native macOS keyboard editing command in headless Chromium.

- macOS defaults to port 5010; other platforms retain 5000. A one-time migration changes saved macOS port 5000 to 5010, preserves custom ports, and permits a later explicit selection of 5000. The tools default is 7010 on macOS. Both READMEs, CHANGELOG and the upcoming release-note draft document this behavior.

## Verification

- Release build and ZIP packaging passed with native ad-hoc signature checks.
- Flutter analysis passed with no issues. The final Flutter suite passed 159
  tests with one Linux-only test skipped, including the missing-cache regression
  and real browser clipboard/QR checks. Logs are in build/macos/flutter-tests.log.
- All six startup/cache/cancellation tests passed after the cache fix.
- Five native Xcode tests passed: visible/enabled traffic lights, minimize and
  restore, zoom and restore, signed file-picker capability, and an actual login
  Keychain write/read/delete with ad-hoc signing.
- The freshly packaged app passed a real visible-window startup check. Its
  bundled core passed HTTP GET/PUT/MOVE/COPY and three start/stop cycles.
- Python script suite: 27 passed, one Linux-only test skipped.
- Python packaging suite: 15 passed, 17 Linux-only tests skipped. All 11 macOS
  packaging boundary tests passed, exercising real ZIPs and Mach-O headers
  with substituted compilation/signing boundaries.

The user verified folder/single-file selection and repeated Start/Stop, including port 5006. macOS ControlCenter owns port 5000, so that conflict is not an orphan FileInfra process.
Live output is in build/macos/manual-app.log. Automated GUI smoke tests and
Xcode test hosts intentionally close their windows after completion. These
closures should be distinguished from an application crash.

Verified 0.5.13 local ZIP SHA-256 (before the release version bump):

    1ea8d4acc770b6ad614a349898518fe0fdea8228c06fc79fb6c1e10f2b7209b8

## Reproduce

Full Xcode is installed in Downloads. First-launch setup is complete. The
system-wide developer directory still points to Command Line Tools; select
full Xcode for the current shell:

    export DEVELOPER_DIR="$HOME/Downloads/Xcode.app/Contents/Developer"
    export PATH="$HOME/.local/share/flutter-3.47.0/bin:$HOME/.local/share/node-v22.24.0-darwin-x64/bin:$PATH"
    export PATH="$HOME/.gem/ruby/3.4.0/bin:$HOME/.local/share/portable-ruby/3.4.5/bin:$PATH"
    export FILEINFRA_CHROMIUM='/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge'
    xcodebuild -version
    flutter pub get
    npm ci --prefix test/browser
    flutter analyze --no-pub
    flutter test --no-pub --reporter expanded
    bash scripts/build_macos.sh x86_64
    python3 scripts/verify_dufs_ffi.py build/macos/output/FileInfra.app/Contents/MacOS/libdufs.dylib
    xcrun swift scripts/verify_macos_gui.swift build/macos/output/FileInfra.app

Native tests open temporary host windows and close them on completion:

    xcodebuild test -workspace macos/Runner.xcworkspace -scheme Runner -configuration Release -destination 'platform=macOS,arch=x86_64' -derivedDataPath build/macos/native-tests -parallel-testing-enabled NO -only-testing:RunnerTests

Python tests use an isolated environment with PyYAML:

    python3 -m venv build/macos/verification-venv
    build/macos/verification-venv/bin/python -m pip install PyYAML
    build/macos/verification-venv/bin/python -m unittest discover -s scripts/tests -p '*_test.py' -v
    build/macos/verification-venv/bin/python -m unittest discover -s test -p '*_test.py' -v

The environment's proxy required explicit http_proxy/https_proxy settings for
CocoaPods. Ruby/OpenSSL's connection to the CocoaPods CDN needed TLS 1.2; the
session used a local Ruby startup script to set that maximum while keeping
certificate verification enabled. This is a machine-specific workaround.

Apple Silicon, macOS 13 and LAN access from another device remain unverified.
The build is ad-hoc signed and without an Apple-verified developer signature. Release preparation uses a
separate branch and a draft release; it does not publish a release tag.

## Native performance probe (2026-12-16)

Isolated loopback transfers of a warm-cache 128 MiB file completed at
904–1279 MiB/s for one client and 3195 MiB/s aggregate for four clients.
The Python client and native server ran in the same process. Native startup
including an HTTP HEAD probe had a 3.23 ms median; stop/listener release had a
0.24 ms median. These timings exclude Flutter UI and its stop settling delay.
After 22 start/stop cycles, open numeric file descriptors remained at 7.
Probe RSS rose from 27.48 to 36.65 MiB after transfers; this short test does not
establish long-term memory behavior. The idle GUI was observed near 0% CPU and
112 MiB RSS. These are virtualized loopback results, not a LAN benchmark.
Raw results: build/macos/native-performance.json.

## Reboot check and release preparation (2026-12-16)

After increasing the guest memory from 12 to 16 GiB and rebooting, macOS
reported 16 GiB, 12 logical CPUs and zero swap usage. The existing macOS
package passed the real-window smoke test and native transfers/restarts again.
Saved port 5006 and the one-time migration flag were retained.

The iPhone 17 Pro simulator (iOS 26.5) booted in about 26 seconds. Initial
system processes were CPU-heavy; they settled while swap stayed at zero.
The iOS simulator build was paused during its first Flutter SDK download to
prioritize the GitHub CI and release preparation requested by the user.

The first release-branch CI run, 49604375050, passed Android, Windows, all
Linux variants and analysis/regressions. All three Apple jobs were cancelled
before receiving a runner: GitHub reported ARM64 hosted-runner capacity
constraints. CI now uses macOS 15 ARM64 with Xcode 26.3 for the ARM64 app,
and macOS 26 Intel runners for Intel macOS and iOS builds.

The ARM64 pool also failed a second allocation attempt. The release workflow
now cross-compiles the ARM64 package on macOS 26 Intel, verifies all ARM64
slices/signatures, and exercises the same pinned core as an Intel host build.
Native ARM64 execution remains a device-test limitation; it is not reported
as covered by the host FFI test. All Apple builds use available Intel runners.

## Release CI follow-up (2026-12-16)

Run 49627841885 passed eight platform/regression jobs. The ARM64 package and
host core built, and four of five native capability tests passed; minimizing
and restoring the window exceeded the test's synchronous five-second waits.
The native tests now run AppKit calls on the main actor and await expectations
asynchronously, with fifteen-second animation waits and cleanup. Host tests
compile only the runner's architecture and check that five tests really pass.
The corrected CI run must pass before release preparation is marked complete.

Downloaded CI's Intel ZIP passed local signature/architecture checks, a real
visible-window startup and authenticated GET/PUT/MOVE/COPY with three restarts.
Nineteen CI packages and checksums were uploaded to the release draft; all
twenty attachments match GitHub's server SHA-256 values. The ARM64 macOS
attachment remains pending successful native CI validation. No tag is published.

Corrected release CI [49639531519](https://github.com/zocs/FileInfra/actions/runs/49639531519)
passed all nine required jobs. Its result-count guard confirms five native
AppKit/capability tests actually passed. All twenty platform packages and
checksums are prepared in the draft; twenty-one server SHA-256 values match
the downloaded artifacts. The release remains unpublished.

## Build optimization verified on 2027-01-01

Full optimized CI passed all eight required jobs. A macOS-only rerun also
passed; reused platform results remain successful and Release is skipped for
main workflow_dispatch. Both macOS architectures are packaged from one fresh
universal Release app, with separately compiled native libraries. Every
Mach-O slice, framework symlink, signature and resource seal is audited,
including after the ZIP round trip. Actual Release signed entitlements are
checked for file-picker permission and absence of debug signing permissions.

The packaged Intel Release app passed native FFI transfers/restarts and a
real visible-window check. All six native AppKit/Keychain/StoreKit tests share
one Debug build and passed with zero failures in both runs. Default local
packaging still rebuilds Flutter; reuse requires an explicit second-package
operation and a matching app version/build.

Complete macOS job duration was 44 min 51 s initially and 35 min 20 s with
confirmed cache hits, versus the original 57 min 22 s. See PERFORMANCE.md and
verification/macos-build-2027-01-01.json for step times and the remaining Xcode
resource-compilation wait.

Reproduce the current two-architecture and native checks:

    bash scripts/build_macos.sh aarch64
    FILEINFRA_MACOS_REUSE_FLUTTER_BUILD=1 bash scripts/build_macos.sh x86_64
    bash scripts/verify_macos_native.sh

CI: https://github.com/zocs/FileInfra/actions/runs/53142938364

## Evidence retention after cleanup (2027-01-02)

The same verified packages are available on [GitHub](https://github.com/zocs/FileInfra/releases/tag/v0.5.17) and [Gitee](https://gitee.com/zocs/FileInfra/releases/tag/v0.5.17). Temporary package/extraction directories and obsolete local Xcode outputs were removed; historical paths above describe evidence locations at the time, not guaranteed current files. SDKs, dependencies and latest iOS 0.5.17+62 simulator app remain. Rebuild removed outputs as needed. See [maintenance](DEVELOPMENT_MAINTENANCE.md) and [cleanup receipt](verification/cache-cleanup-2027-01-02.json).
