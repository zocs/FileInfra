# Tools browser button — 0.5.15

The tools address row now has a separate 48dp browser button. It launches the
current tools URL with `LaunchMode.externalApplication`, preserving fallback
ports and IPv6 formatting. Clicking the address still copies it; the QR
button remains available. A missing tools endpoint has no launch button.

Launch rejection or plugin exceptions display localized guidance in English,
Simplified Chinese and Traditional Chinese. The widget checks `mounted`
before showing an asynchronous failure message. No preliminary `canLaunch`
query blocks a valid browser launch.

Changed code reviewed: the address row, launcher method, localization keys,
new tests, version and release metadata. The row keeps its URL in `Expanded`
and the button outside the copy gesture, preserving small-screen layout.

Validation on 2026-12-17:

- Flutter analysis: no issues.
- Full local suite: **179 tests passed**, including existing layout, contrast,
  accessibility, localization and browser clipboard tests.
- Five dedicated widget tests verify the actual IPv4 fallback port, IPv6 URL,
  external browser flags, rejection/exception feedback and missing endpoint.
- F-Droid preparation: **28 PASS, 1 WARN, 0 FAIL**; source pin references a
  previously pushed commit containing 0.5.15+60.

Release validation completed:

- The actual macOS app test opened a live tools endpoint through the native
  browser plugin; HTTP returned 200 and no launch-failure message appeared.
- Local macOS release ZIP passed signatures, architectures and ZIP extraction;
  real window startup and native transfers with three restarts passed.
- [Tag CI 49886489945](https://github.com/zocs/FileInfra/actions/runs/49886489945):
  **10/10 jobs passed**, including five native macOS capability tests, one
  StoreKit repeat-purchase test and automatic Release.
- [v0.5.15](https://github.com/zocs/FileInfra/releases/tag/v0.5.15) published
  on 2026-12-17 at 04:39:31 Asia/Shanghai. All twenty packages plus checksums
  were downloaded; twenty-one server hashes/sizes matched and checksum checks
  passed for every package. Published macOS/iOS metadata is 0.5.15+60.

On iOS, switching to an external browser may suspend the sharing app. This
existing platform limitation is stated in the release notes; the button does
not add background execution support.
