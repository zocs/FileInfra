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

On iOS, switching to an external browser may suspend the sharing app. This
existing platform limitation is stated in the release notes; the button does
not add background execution support.
