# Current FileInfra screenshots

Captured on 2026-12-16 from the actual Flutter application on an iPhone 17 Pro
simulator running iOS 26.5. The host is macOS 26.7.3 x86_64 under Reims-go.
Both languages use the light teal theme and FileInfra 0.5.14.
The capture test reads the app's package version so future screenshots do not
retain a hard-coded version label.

- `en/` contains English home, file-server QR and settings screens.
- `zh/` contains the same screens in Simplified Chinese.
- The file server is actually running on 5010; Tools uses 7010.
- Files under “FileInfra Demo” are generated fixtures, not user files.
- Images are original 1206 × 2622 PNG captures, without retouching. Screen
  backlight brightness does not alter their exported pixels. The QR sheet
  intentionally dims the interface behind it.
- Copies under `fastlane/metadata/ios/` prepare bilingual store screenshots.
  They do not indicate App Store submission or approval.
- Android `legacy-android-*.jpg` images are historical Android captures;
  iOS images have not been substituted into Android store metadata.

Reproduce after building the matching simulator native core:

```bash
bash scripts/build_ios.sh simulator
flutter drive --disable-dds \
  --driver=test_driver/screenshots_driver.dart \
  --target=integration_test/screenshots_test.dart -d <simulator-udid> --no-pub
```

On this Flutter/host combination DDS stalled the driver connection;
`--disable-dds` lets the driver connect to the VM service directly.

## Current use (2027-01-02)

These remain original 0.5.14 screenshots captured on 2026-12-16, not recaptured v0.5.17 images. The normal 0.5.17 simulator app was separately built, installed and visually checked; see [iOS verification](../../IOS_VERIFICATION.md). Cleanup retained that simulator app and these tracked images.
