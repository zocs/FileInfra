import Cocoa
import FlutterMacOS
import Security
import XCTest

class RunnerTests: XCTestCase {
  // Wait for Dart's window_manager initialization, not just Cocoa nib loading.
  private func readyWindow() throws -> NSWindow {
    let ready = NSPredicate { _, _ in
      NSApplication.shared.windows.contains { window in
        window.contentViewController is FlutterViewController &&
          window.isVisible && window.title == "FileInfra" &&
          !window.styleMask.contains(.fullSizeContentView)
      }
    }
    let expectation = XCTNSPredicateExpectation(predicate: ready, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 25), .completed,
                   "Dart must show the window with the native title bar")
    return try XCTUnwrap(NSApplication.shared.windows.first {
      $0.contentViewController is FlutterViewController && $0.isVisible
    })
  }

  func testNativeTrafficLightsAreVisibleAndEnabled() throws {
    let window = try readyWindow()
    XCTAssertTrue(window.styleMask.contains(.titled))
    XCTAssertFalse(window.styleMask.contains(.fullSizeContentView))
    for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      let button = try XCTUnwrap(window.standardWindowButton(kind))
      XCTAssertFalse(button.isHiddenOrHasHiddenAncestor)
      XCTAssertTrue(button.isEnabled)
    }
  }

  func testFilePickerCapabilityIsSignedIntoTheApp() throws {
    _ = try readyWindow()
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

  func testLoginKeychainRoundTripWithAdHocSigning() throws {
    _ = try readyWindow()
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

  func testNativeMinimizeAndRestore() throws {
    let window = try readyWindow()
    window.miniaturize(nil)
    let minimized = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in window.isMiniaturized }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [minimized], timeout: 5), .completed)
    window.deminiaturize(nil)
    let restored = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in !window.isMiniaturized && window.isVisible }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 5), .completed)
  }

  func testNativeZoomAndRestore() throws {
    let window = try readyWindow()
    let original = window.frame
    window.zoom(nil)
    let zoomed = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in !NSEqualRects(window.frame, original) }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [zoomed], timeout: 5), .completed)
    window.zoom(nil)
    let restored = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in NSEqualRects(window.frame, original) }, object: nil)
    XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 5), .completed)
  }
}
