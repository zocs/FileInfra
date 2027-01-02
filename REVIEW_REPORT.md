# Code review records

## 0.5.17 review and fixes (2027-01-01)

Reviewed the current application, service lifecycle, Android integration and build scripts. Fixed startup authentication changing during persistence, out-of-order credential saves, custom permission conflicts, exit preference persistence, active log paths, stalled WebSocket shutdown and stale session messages, Android aggregate/abbreviated release signing checks, and Docker unsigned-option forwarding. Added the selected copyright attribution to About, LICENSE and the READMEs.

Local validation before release preparation: Flutter analysis has no issues; all 195 tests passed after installing Node dependencies, including the real browser regression. Script tests passed with platform/tool skips. Four real Gradle fixture tests covering eleven invocations passed using temporary JDK 17 and Gradle 8.14; the fixture checks task resolution and signing selection, not actual APK signatures. Tests reproduced the authentication/save races and the stalled-client/late-message failures before the fixes. Preflight CI passed all nine required jobs; tag CI passed all ten jobs. All 21 original published assets were downloaded and verified against GitHub sizes/digests and the twenty package checksums; APK signatures, Apple versions/architectures/signatures and Intel native transfers/restarts passed. See verification/published-v0.5.17.json.

## Apple-platform change review

Reviewed on 2026-12-16 against `main` and release candidate `d457277`.
The scope is all changed first-party code, build configuration, tests and
documentation for 0.5.14 plus the iOS/StoreKit development branch. “Full
review” describes this change scope, not 100% test coverage or a guarantee
that the entire project has no defects. Vendored dependencies were not
re-audited; generated lockfiles and integration references were checked.

## Review coverage

| Area | Reviewed behavior | Evidence |
|---|---|---|
| macOS window and capabilities | Native title bar, traffic lights, file-picker entitlement, ad-hoc login Keychain | Five native tests in release candidate; Flutter accessibility test |
| Server configuration | macOS/iOS 5010, separate once-only migration, custom ports, preservation of legacy credentials | Platform and persistence tests |
| Service lifecycle and FFI | Static iOS loading, export binding commits atomically, start cancellation, log fallback, cleanup, same core ABI | iOS lifecycle tests and simulator real transfers |
| Native build scripts | Pinned source/lockfile, device/simulator SDKs and archives, deployment target, linker exports | Seven source/build tests; actual ARM64 device and Intel simulator builds |
| Apple project integration | CocoaPods references, xcconfigs, generated registrants, minimum OS, framework linking | Successful local macOS and iOS builds |
| StoreKit native plugin | Allowlisted consumables, Apple prices, verification, revocation, cancellation, pending/busy guards, interrupted transaction finish | Swift compilation; native transaction execution still blocked locally |
| Support UI | Loading/retry, no fake price, only known products/statuses, prevent duplicate purchase and closing while busy | Eight support tests; three-language localization parity tests |
| CI and release | Intel runner fallback, cross-compile limits, exact XCTest result counts, static iOS symbol checks, unsigned artifacts | Release CI and workflow review |
| Screenshots and documentation | Both READMEs, changelog, privacy, setup/verification docs, actual bilingual screenshots and metadata provenance | Six screenshot captures and visual inspection |
| Verification tooling | Private loopback, temporary fixture files, authenticated transfers, stop/listener checks, atomic endurance reports | Endurance test in progress |

## Findings and fixes

1. **iOS child-process startup cannot support a normal iOS application.**
   Replaced it with a statically linked Rust library and removed obsolete
   child-process lifecycle state and tests. Device and simulator archives
   are kept separate to prevent linking the wrong platform slice.
2. **A failed export lookup could leave the FFI loader marked as loaded.**
   Resolve every native function before committing loader state. Missing
   static exports now produce a retryable startup error.
3. **Missing or unwritable cache directories could prevent native startup.**
   Create parents first; omit `--log-file` if the log cannot be opened.
   Regression checks prove the core is reached without a log argument.
4. **A zero-test XCTest invocation can report success.** CI now checks the
   result bundle for exactly five native capability tests and one separate
   Debug StoreKit test. Release builds contain no XCTest availability bypass.
5. **Payment results need strict success handling.** Unknown products and
   statuses are rejected; unverified or revoked purchases cannot show success.
   Cancellation shows no thanks message, pending approval prevents repeat
   requests, and catalog failures never substitute example prices.
6. **Old screenshot branding and Android-specific iOS guidance misrepresented
   the current app.** Replaced README images with actual English/Chinese iOS
   captures, shortened long internal paths, and added foreground guidance.
7. **StoreKit alone does not make a distributable store app.** Direct macOS
   ZIPs hide purchases. Store setup documents product review, agreements,
   signing, sandbox permissions and security-scoped folder access.
8. **Picker failures on Apple/Windows/Android showed Linux portal guidance.**
   Keep portal instructions on Linux and use a localized retry/access message
   elsewhere. Screenshot automation also reads the installed package version
   to avoid retaining an old version label on future captures.
9. **Unavailable folder selections could expose their parent instead.**
   Reject missing folders and unexpected file paths without changing the
   previous share. Treat an empty result as cancellation and ignore results
   after page disposal. Four real widget callbacks cover these cases.
   The restart hint is now visible while running, making deferred configuration
   changes clear.

## Validation

- Flutter analysis: no issues; full suite: **173 passed, one platform skip**.
  Four file-picker callback tests run on Apple/Windows; Linux's separate native
  chooser is outside those cases and is skipped there.
- Python script suite: **28 tests, one platform skip, successful** (PyYAML
  installed in an isolated local environment).
- Actual iOS simulator test: authenticated GET/PUT/MOVE/COPY/DELETE, clipboard
  POST/GET, three restarts and released-port rebind passed.
- Six bilingual screenshot captures passed; all six images were inspected.
- Latest unsigned device build: **26.4 MB**, ARM64, iOS 15.0 minimum, all
  three dufs FFI symbols present. macOS release app also built successfully.
- The latest macOS Intel ZIP passed architecture, signature, framework
  symlink and resource-seal checks after a real ZIP extraction round trip.
- Downloaded release CI's Intel ZIP also passed signature/architecture,
  real-window startup and authenticated native transfers/restarts. Uploaded
  draft-release packages and checksums match GitHub's server SHA-256 values.
- Latest packaged macOS app passed the real-window smoke check and native
  GET/PUT/MOVE/COPY with three restarts. A separate 128 MiB transfer check
  passed full-file hashing, HEAD, Unicode/empty files, 64 range downloads
  with eight clients, invalid-range rejection and ten stops during active
  downloads. Its 232.3 MiB/s includes Python hashing/allocation and is a
  loopback check, not an estimate of LAN throughput.
- Endurance tooling now records the library SHA-256 and UTC start time,
  validates descriptor sampling and avoids a negative wait at the duration
  boundary. A ten-second accelerated script check passed with 21 cycles.
- Final development CI [49653061873](https://github.com/zocs/FileInfra/actions/runs/49653061873):
  all nine required jobs passed. Five native macOS capability tests and one
  StoreKit test passed, confirming all three consumables and a repeat purchase.
- Native endurance: **14,520.03 seconds, 485 cycles, zero failures**, descriptors
  stayed at seven. See [stability verification](STABILITY_VERIFICATION.md) for
  raw data, library provenance and test limits.

## Remaining release limits

Version 0.5.14 is published. Tag CI 49724414004 passed all ten jobs after
retrying a DNS failure; all twenty-one published attachments match server
SHA-256 and size. These results do not remove the device/store limits below.

Native StoreKitTest execution reached the test but the Reims-go host returned
`SKInternalErrorDomain Code=3` configuring its local store. Hosted XCTest also
had an IDE-session connection problem. This is recorded as blocked, not a
passing local-host purchase test. The same native test subsequently passed
on GitHub's Apple runner with one actual test and zero failures.
Sandbox/TestFlight verification and App Store Connect product configuration
remain necessary.

Physical iPhone transfers, screen lock/background behavior, persisted access
to external Files providers, native Apple Silicon execution and signed Mac
App Store sandbox behavior remain unverified. iOS is experimental and
foreground-only operation is the tested scope.

## Build and packaging follow-up (2027-01-01)

The iOS device output now includes a standard unsigned IPA. Packaging validates
its iPhoneOS metadata, executable, Payload structure and archive integrity,
rejects simulator/signed root bundles and preserves framework symlinks. Four
boundary tests passed. The newly built CI IPA was downloaded and verified for
ARM64, iOS 15+, 0.5.17+62 and native FFI exports. The published IPA instead
retains the original v0.5.17 app executable via repackaging.

macOS builds previously compiled the universal app in two architecture jobs
and built native tests in separate Release/Debug DerivedData trees. Packaging
now builds the universal app once, compiles each native core and verifies both
archives. Six native tests share one Debug build; actual Release entitlements,
FFI and window startup remain separately audited. Fourteen macOS packaging
boundary tests and two native-test command/result guards passed.

Full CI and the macOS cache rerun passed; all six native cases executed with
zero failures in each run. The original macOS job took 57 min 22 s, the first
optimized run 44 min 51 s, and the cache rerun 35 min 20 s. Timestamped evidence
and the remaining Xcode resource-compilation wait are in PERFORMANCE.md and
verification/macos-build-2027-01-01.json. Published asset/checksum/link evidence
is in verification/published-v0.5.17.json.

## Distribution and maintenance follow-up (2027-01-02)

Gitee v0.5.17 contains the same 22 verified attachments as GitHub, with 44 direct bilingual links and no emoji. Tags and original executables were preserved. Obsolete outputs and duplicate downloads were cleaned; project source remained clean. Original/linked Windows VMs were inspected without finding FileInfra/DufsHub caches; other projects were preserved. This maintenance does not claim a new build/test result. Receipts: [Gitee](verification/gitee-v0.5.17.json), [cleanup](verification/cache-cleanup-2027-01-02.json).
