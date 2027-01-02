# Efficiency investigation

Measured on 2026-12-26 against the original ca1e161 snapshot, on macOS x86_64.
The experiments cover build time, UI work, transfer throughput, and CPU/memory.
A 10× improvement is established for unchanged native rebuilds only. Results
do not imply a 10× improvement in every workflow or on every device.

## Retained changes

### Native rebuilds: about 40× faster

The original unchanged native build took 30.03 seconds. Three warm runs of the
final guarded implementation took 0.829, 0.759, and 0.724 seconds: median 0.759
seconds, approximately 39.6× faster. The original cold build took 347 seconds;
that is a different workload and is excluded from the speedup calculation.

The script now reuses an already-present immutable commit rather than fetching
it every time, skips installation checks for present Rust targets, and avoids
changing the timestamp of an unchanged FFI shim. Changed shim content receives
a new timestamp even when the input file is older, so Cargo recompiles it.

Packaging now respects absolute and relative CARGO_TARGET_DIR values on all
platform branches. The Android/Linux Docker wrappers persist Cargo targets,
Flutter build outputs, and .dart_tool separately from refreshed source files.
Compiler fingerprints still govern reuse. Docker is unavailable on this host;
volume/staging contracts passed an executable boundary regression, but complete
Docker build durations were not measured.

Reproduce a native rebuild with:

    bash scripts/build_dufs.sh macos-x86_64

Time an unchanged second run separately from the first build or a source change.

### Home-page updates: unrelated rebuilds eliminated

The home page previously subscribed to every server notification. Updating
request statistics rebuilt the entire page and invalidated the QR selector even
when the address was unchanged. The home page now selects the state its controls
need, and the statistics have their own consumer.

For twenty request updates, the regression measured:

| Measurement | Before | After |
|---|---:|---:|
| Home-page rebuilds | 20 | 0 |
| QR widget rebuilds | 20 | 0 |
| Debug test elapsed | 1.291 s | 0.284–0.329 s |

The first after run was approximately 4.5× faster. These are debug widget-test
times, not release frame timings or a whole-app CPU benchmark. The test also
checks that the visible counter advances and that an address change still
rebuilds the QR. Avoiding these builds removes unnecessary CPU and allocation
work; no whole-app memory reduction is claimed.

## Native transfers and resources

A generated 128 MiB file was downloaded over authenticated private loopback,
with one and four concurrent clients and SHA-256 checking on every download.
Five baseline rounds measured median throughput of 402.9 MiB/s for one client
and 1744.8 MiB/s aggregate for four. Median process CPU time per round was 0.524
and 1.522 seconds respectively; peak process RSS was 28.30 MiB.

CPU and memory include the native core and Python clients. Later runs showed
material timing variation, so small differences should not be interpreted as
an optimization. A later idle seven-round run measured 382.1 MiB/s for one client,
1190.3 MiB/s for four, and 29.47 MiB peak RSS. This spread is too large to claim
a native performance gain from these measurements. Loopback and warm files also do not represent Wi-Fi, cold disk,
or the performance of Android/iOS devices. A 1 Gbit/s link has a theoretical
ceiling of about 119 MiB/s before overhead.

A two-worker runtime prototype measured 398.4 MiB/s for one client, 1555.0 MiB/s
for four, and 28.88 MiB peak RSS. It provided no demonstrated benefit and was
discarded. The production native listener/runtime remains unchanged. There is
no measured 10× native transfer, CPU, or memory improvement.

The reusable local benchmark and JSON/log evidence are under the ignored
build/review-2026-12-26 directory. They are local measurement artifacts, not
release evidence or a CI benchmark gate.

## Validation

- Flutter 3.47.0 / Dart 3.13.0 analysis: no issues.
- Full Flutter suite: 179 passed, one optional browser-test skip.
- Focused UI regression passed after its source-based failure was reproduced.
- Python script suite: 33 discovered, 32 passed, one Linux-only skip.
- Python desktop suite: 32 discovered, 15 passed, 17 Linux-only skips.
- Real-Cargo regression proved that changed, older-dated shim content recompiles.
- Real native authenticated GET/PUT/MOVE/COPY and three restarts passed.
- Shell syntax and git diff whitespace checks passed.

The official SDK files needed for local analysis/tests were extracted and
verified by archive CRC. Its local Git metadata was initialized for the tooling;
the framework revision displayed by that installation is local metadata.
No release packages were built or published, and no physical-device, Docker,
release-frame, or real-LAN performance measurements are claimed.

## Next measurements

Measure small-file latency, uploads, concurrent downloads, and CPU per GiB on
the actual deployment devices/network before changing native buffering or
thread counts. Capture release-mode frame timings during transfers and startup
before moving FFI work off the UI isolate; any such change must serialize native
start/stop and preserve cancellation. Compare complete Docker cold, unchanged,
and one-file-edit builds on a Docker-capable host.

## macOS CI compilation optimization (2027-01-01)

The v0.5.17 tag CI (run 53129539421) measured 12.83 minutes for ARM64 build/
packaging, 1.67 minutes for Intel core verification, 18.77 minutes for Release
native tests, and 22.53 minutes for separate Debug StoreKit tests. The Intel
packaging job separately took 17.50 minutes. These are step durations, not
summed wall time across parallel jobs.

The new workflow builds the universal Flutter app once and packages both
architectures with separately compiled Rust libraries. All six native tests
share one Debug build and DerivedData directory. Packaged Release permissions
are checked from actual signed entitlements; architecture, signatures, ZIP
round trips, Intel FFI and GUI checks remain required. Flutter, compiled Cargo,
Pods and Xcode build outputs are cached with compiler/toolchain-aware keys.

Measured complete macOS job times (including setup, checks and cache overhead):

| Condition | Job time | Change from baseline |
|---|---:|---:|
| v0.5.17 original ARM64 job | 57 min 22 s | baseline |
| Optimized first run, empty new caches | 44 min 51 s | 22% shorter |
| Same-source rerun, three cache hits | 35 min 20 s | 38% shorter |

The first run's two-architecture packaging took 18 min 30 s and native
validation 19 min 53 s. The cached rerun took 11 min 15 s and 18 min 27 s,
respectively. All six native tests passed in both runs; actual XCTest execution
was 49.828 s / 51.714 s. Cache hits for Flutter SDK, Pub packages and compiled
outputs were confirmed from logs, rather than inferred from job success.

The longest remaining log gap was 982 s immediately after the cached native
build invoked ibtool for MainMenu.xib. The Xcode build still has a substantial
resource-compilation wait; compiled caches do not remove every step. These
are one observed run per condition on hosted Intel runners, with identical
source for the two optimized runs; future source/toolchain changes can require
more compilation.

Evidence: [cold CI](https://github.com/zocs/FileInfra/actions/runs/53142938364/attempts/1),
[cached CI](https://github.com/zocs/FileInfra/actions/runs/53142938364/attempts/2),
[recorded durations](verification/macos-build-2027-01-01.json).

## Cache maintenance (2027-01-02)

Obsolete local macOS 0.5.16 outputs, test caches, duplicate release downloads and old Linux-host builds were removed. GitHub Actions caches, SDKs, dependency caches, Pods and latest iOS simulator build remain. These changes do not alter the measured CI timings. The next local macOS/test run must regenerate removed outputs. Historical binary paths may no longer exist; locally archived logs and versioned JSON retain evidence. See [maintenance](DEVELOPMENT_MAINTENANCE.md).
