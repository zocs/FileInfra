import Cocoa
import FlutterMacOS
import Security
import StoreKitTest
import fileinfra_support
import XCTest

class RunnerTests: XCTestCase {
  @MainActor
  func testStoreKitConsumablesCanBePurchasedRepeatedly() async throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent().deletingLastPathComponent()
    let session = try SKTestSession(contentsOf: root.appendingPathComponent("assets/storekit/FileInfra.storekit"))
    session.resetToDefaultState()
    session.clearTransactions()
    session.disableDialogs = true
    defer { session.clearTransactions(); session.resetToDefaultState() }
    let store = FileinfraSupportPlugin()
    func call(_ method: String, _ arguments: Any? = nil) async -> Any? {
      await withCheckedContinuation { continuation in
        store.handle(FlutterMethodCall(methodName: method, arguments: arguments)) { value in
          continuation.resume(returning: value)
        }
      }
    }
    let available = await call("available")
    XCTAssertEqual(available as? Bool, true)
    let catalog = await call("products")
    let products = try XCTUnwrap(catalog as? [[String: String]])
    XCTAssertEqual(products.count, 3)
    guard products.count == 3 else { return }
    for product in products {
      XCTAssertFalse(try XCTUnwrap(product["price"]).isEmpty)
      let result = await call("purchase", product["id"])
      XCTAssertEqual(result as? String, "purchased")
    }
    let repeated = await call("purchase", products.first?["id"])
    XCTAssertEqual(repeated as? String, "purchased")
  }
  // Wait for Dart's window_manager initialization, not just Cocoa nib loading.
  @MainActor
  private func readyWindow() async throws -> NSWindow {
    let ready = NSPredicate { _, _ in
      NSApplication.shared.windows.contains { window in
        window.contentViewController is FlutterViewController &&
          window.isVisible && window.title == "FileInfra" &&
          !window.styleMask.contains(.fullSizeContentView)
      }
    }
    let expectation = XCTNSPredicateExpectation(predicate: ready, object: nil)
    await fulfillment(of: [expectation], timeout: 25)
    return try XCTUnwrap(NSApplication.shared.windows.first {
      $0.contentViewController is FlutterViewController && $0.isVisible
    })
  }

  @MainActor
  func testNativeTrafficLightsAreVisibleAndEnabled() async throws {
    let window = try await readyWindow()
    XCTAssertTrue(window.styleMask.contains(.titled))
    XCTAssertFalse(window.styleMask.contains(.fullSizeContentView))
    for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      let button = try XCTUnwrap(window.standardWindowButton(kind))
      XCTAssertFalse(button.isHiddenOrHasHiddenAncestor)
      XCTAssertTrue(button.isEnabled)
    }
  }

  @MainActor
  func testFilePickerCapabilityIsSignedIntoTheApp() async throws {
    _ = try await readyWindow()
    var code: SecCode?
    XCTAssertEqual(SecCodeCopySelf([], &code), errSecSuccess)
    var staticCode: SecStaticCode?
    XCTAssertEqual(SecCodeCopyStaticCode(try XCTUnwrap(code), [], &staticCode), errSecSuccess)
    var information: CFDictionary?
    XCTAssertEqual(SecCodeCopySigningInformation(try XCTUnwrap(staticCode),
      SecCSFlags(rawValue: kSecCSSigningInformation), &information), errSecSuccess)
    let info = try XCTUnwrap(information as? [String: Any])
    let entitlements = try XCTUnwrap(info[kSecCodeInfoEntitlementsDict as String] as? [String: Any])
    XCTAssertEqual(entitlements["com.apple.security.files.user-selected.read-write"] as? Bool, true)
    XCTAssertEqual(entitlements["com.apple.security.app-sandbox"] as? Bool, false)
  }

  @MainActor
  func testLoginKeychainRoundTripWithAdHocSigning() async throws {
    _ = try await readyWindow()
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "fileinfra-macos-verification",
      kSecAttrAccount as String: UUID().uuidString,
      kSecUseDataProtectionKeychain as String: false,
    ]
    defer { SecItemDelete(query as CFDictionary) }
    let value = Data("temporary verification value".utf8)
    var write = query
    write[kSecValueData as String] = value
    XCTAssertEqual(SecItemAdd(write as CFDictionary, nil), errSecSuccess)
    var read = query
    read[kSecReturnData as String] = true
    var result: CFTypeRef?
    XCTAssertEqual(SecItemCopyMatching(read as CFDictionary, &result), errSecSuccess)
    XCTAssertEqual(result as? Data, value)
  }

  @MainActor
  func testNativeMinimizeAndRestore() async throws {
    let window = try await readyWindow()
    defer { window.deminiaturize(nil); window.makeKeyAndOrderFront(nil) }
    window.miniaturize(nil)
    let minimized = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in window.isMiniaturized }, object: nil)
    await fulfillment(of: [minimized], timeout: 15)
    window.deminiaturize(nil)
    window.makeKeyAndOrderFront(nil)
    let restored = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in !window.isMiniaturized && window.isVisible }, object: nil)
    await fulfillment(of: [restored], timeout: 15)
  }

  @MainActor
  func testNativeZoomAndRestore() async throws {
    let window = try await readyWindow()
    let original = window.frame
    window.zoom(nil)
    let zoomed = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in !NSEqualRects(window.frame, original) }, object: nil)
    await fulfillment(of: [zoomed], timeout: 15)
    window.zoom(nil)
    let restored = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in NSEqualRects(window.frame, original) }, object: nil)
    await fulfillment(of: [restored], timeout: 15)
  }
}
