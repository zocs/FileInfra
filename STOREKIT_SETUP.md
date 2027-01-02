# App Store support purchases

FileInfra uses StoreKit 2 consumables for optional, one-time support. Tips
unlock no features, create no stored credit and never renew automatically.
The app displays the localized prices returned by Apple.

## App Store Connect

Create these consumable products for the FileInfra application:

| Product ID | Suggested display name |
|---|---|
| cc.merr.fileinfra.coffee.small | Small coffee / 小杯咖啡 |
| cc.merr.fileinfra.coffee.medium | Large coffee / 大杯咖啡 |
| cc.merr.fileinfra.coffee.large | Coffee and a snack / 咖啡与点心 |

Set actual price tiers, localized descriptions and review screenshots in
App Store Connect. Complete Apple's paid-app agreement, tax and banking
details. Register the app with the correct bundle ID and enable In-App
Purchase for the signed iOS/Mac App Store builds. Submit products for review
with the app as required. Local product IDs are a configuration contract,
not evidence that the products exist in a developer account.

The repository's StoreKit configuration contains example prices only for
local testing. They do not set App Store pricing or enable real payments.
The project does not contain Apple credentials or merchant accounts.

## Distribution

- iOS uses the system StoreKit purchase sheet when products are available.
- Mac App Store builds use the same verified purchase flow.
- Release macOS ZIPs without an App Store receipt hide the purchase button.
- The current macOS ZIP is unsandboxed and is not a Mac App Store package.
  Signed store distribution also needs sandbox entitlements and validation of
  security-scoped folder access; adding StoreKit does not complete that work.
- Windows, Linux and Android do not register the Apple payment plugin.
- If products are unavailable or payments are restricted, the UI reports
  that state; it does not substitute a price or a website checkout.

Only verified transactions for the allowlisted consumables are finished.
Cancelled purchases show no success message. Pending purchases show a
waiting message and prevent repeat requests for that product while the
native plugin remains active. Verified deferred transactions are finished
through Transaction.updates. Tips grant nothing that needs restoring.

## Testing

Native XCTest uses Apple StoreKitTest and a local configuration. StoreKitTest
is linked only into the test bundle, not the application plugin. No real
Apple account is charged by the local configuration.

    xcodebuild test -workspace macos/Runner.xcworkspace -scheme Runner -configuration Debug -destination 'platform=macOS,arch=x86_64' -derivedDataPath build/macos/storekit-tests -only-testing:RunnerTests/RunnerTests/testStoreKitConsumablesCanBePurchasedRepeatedly

On the Reims-go host, the hosted XCTest runner could not establish its IDE
session. A standalone test did execute, but StoreKitTest returned
`SKInternalErrorDomain Code=3` while configuring its local store and supplied
no products. Local native purchase verification is therefore blocked, not
passed. Flutter UI tests verify cancellation, pending state, errors and
duplicate-request prevention without charging an account. Run the native
test on a supported Apple host before enabling purchases for distribution.

GitHub CI [49653061873](https://github.com/zocs/FileInfra/actions/runs/49653061873)
subsequently passed the native test on an Intel Apple runner: **one test, zero
failures**. It loaded all three localized consumables, purchased each through
the plugin, finished the verified transactions and purchased the first one
again. The separate capability suite passed five tests. Result-count guards
check the actual XCTest reports. This verifies local StoreKit configuration;
it does not charge an account or verify production/Sandbox products.

Use Sandbox/TestFlight to verify the final signed build, purchase cancellation,
Ask to Buy approval, storefront prices and account restrictions before
shipping. Local tests do not replace App Store review or sandbox testing.

## 隐私与说明

“请我喝杯咖啡”是自愿的一次性内购赞助，不是订阅或慈善募捐。Apple
处理付款；FileInfra 不读取支付卡、银行或账单信息。正常文件分享不依赖
购买，也不会因此联网请求价格。进入赞助页面后才查询商品。
正式收款前需在 App Store Connect 配置商品并完成协议、税务、银行及审核。

## Current verification and distribution (2027-01-02)

All six native macOS tests, including the three consumables and repeat purchase, passed in both [optimized CI attempts](https://github.com/zocs/FileInfra/actions/runs/53142938364). Use the combined suite via scripts/verify_macos_native.sh; the single-test command above is for focused troubleshooting. GitHub/Gitee macOS packages use the same executables and hide purchases without an App Store receipt. Gitee publication and signing an unsigned IPA do not establish App Store readiness. Removed build outputs need regeneration; see [maintenance](DEVELOPMENT_MAINTENANCE.md).
