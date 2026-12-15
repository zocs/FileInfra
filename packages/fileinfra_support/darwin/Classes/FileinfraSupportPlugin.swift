import Foundation
import StoreKit
#if os(iOS)
import Flutter
#else
import FlutterMacOS
#endif

public class FileinfraSupportPlugin: NSObject, FlutterPlugin {
  private static let identifiers: Set<String> = [
    "cc.merr.fileinfra.coffee.small", "cc.merr.fileinfra.coffee.medium", "cc.merr.fileinfra.coffee.large",
  ]
  private var products: [String: Product] = [:]
  private var purchasing = false
  private var pendingProducts: Set<String> = []
  private var updates: Task<Void, Never>?

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
    let messenger = registrar.messenger()
    #else
    let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(name: "cc.merr.fileinfra/support", binaryMessenger: messenger)
    let instance = FileinfraSupportPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  private func startUpdates() {
    guard updates == nil else { return }
    updates = Task { @MainActor [weak self] in
      // Reconcile interrupted tips when the support page is opened.
      for await result in Transaction.unfinished {
        if case .verified(let transaction) = result,
           Self.identifiers.contains(transaction.productID) {
          await transaction.finish()
        }
      }
      for await result in Transaction.updates {
        if case .verified(let transaction) = result,
           Self.identifiers.contains(transaction.productID) {
          await transaction.finish()
          self?.pendingProducts.remove(transaction.productID)
        }
      }
    }
  }

  deinit { updates?.cancel() }

  private var available: Bool {
    #if os(iOS)
    return true
    #else
    #if DEBUG
    return true // Allows local Xcode StoreKit testing.
    #else
    // Direct ZIP builds cannot initiate App Store payments.
    return Bundle.main.appStoreReceiptURL.map {
      FileManager.default.fileExists(atPath: $0.path)
    } ?? false
    #endif
    #endif
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "available": result(available)
    case "products":
      guard available else { result([]); return }
      startUpdates()
      Task { @MainActor in
        do {
          let fetched = try await Product.products(for: Self.identifiers)
          let tips = fetched.filter { $0.type == .consumable }
          products = Dictionary(uniqueKeysWithValues: tips.map { ($0.id, $0) })
          result(tips.sorted { $0.price < $1.price }.map { ["id": $0.id, "price": $0.displayPrice] })
        } catch { result(FlutterError(code: "store_unavailable", message: "Unable to load App Store products.", details: nil)) }
      }
    case "purchase":
      guard available, AppStore.canMakePayments else {
        result(FlutterError(code: "payments_unavailable", message: "App Store payments unavailable.", details: nil)); return
      }
      guard !purchasing else {
        result(FlutterError(code: "purchase_busy", message: "A purchase is already in progress.", details: nil)); return
      }
      guard let id = call.arguments as? String, Self.identifiers.contains(id), let product = products[id] else {
        result(FlutterError(code: "unknown_product", message: "Load the available products first.", details: nil)); return
      }
      if pendingProducts.contains(id) { result("pending"); return }
      purchasing = true
      Task { @MainActor in
        defer { purchasing = false }
        do {
          switch try await product.purchase() {
          case .success(let verification):
            guard case .verified(let transaction) = verification, transaction.productID == id,
                  transaction.revocationDate == nil else {
              result(FlutterError(code: "verification_failed", message: "Purchase could not be verified.", details: nil)); return
            }
            await transaction.finish()
            result("purchased")
          case .pending:
            pendingProducts.insert(id)
            result("pending")
          case .userCancelled: result("cancelled")
          @unknown default: result(FlutterError(code: "unknown_result", message: "Unknown purchase result.", details: nil))
          }
        } catch { result(FlutterError(code: "purchase_failed", message: "Purchase did not complete.", details: nil)) }
      }
    default: result(FlutterMethodNotImplemented)
    }
  }
}
