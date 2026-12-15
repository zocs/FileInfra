// Require a real macOS window and continued startup from a packaged app.
// Usage: xcrun swift scripts/verify_macos_gui.swift /path/to/FileInfra.app
// Run in a logged-in macOS desktop session. No screenshots or UI automation.
import Cocoa
import Darwin

guard CommandLine.arguments.count == 2 else {
  fputs("Usage: xcrun swift scripts/verify_macos_gui.swift /path/to/FileInfra.app\n", stderr)
  exit(2)
}

let app = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
guard let bundle = Bundle(url: app), let executable = bundle.executableURL else {
  fputs("ERROR: App bundle has no executable: \(app.path)\n", stderr)
  exit(1)
}

let temporary = FileManager.default.temporaryDirectory
  .appendingPathComponent("fileinfra-macos-gui-\(UUID().uuidString)")
try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
let logURL = temporary.appendingPathComponent("startup.log")
FileManager.default.createFile(atPath: logURL.path, contents: nil)
let log = try FileHandle(forWritingTo: logURL)
let process = Process()
process.executableURL = executable
process.standardInput = FileHandle.nullDevice
process.standardOutput = log
process.standardError = log

func verify() throws {
  try process.run()
  defer {
    // Only terminate the process created by this verifier.
    if process.isRunning {
      process.terminate()
      let deadline = Date().addingTimeInterval(5)
      while process.isRunning && Date() < deadline {
        Thread.sleep(forTimeInterval: 0.1)
      }
      if process.isRunning { kill(process.processIdentifier, SIGKILL) }
    }
    process.waitUntilExit()
  }
  let deadline = Date().addingTimeInterval(25)
  var windowSince: Date?
  while Date() < deadline {
    guard process.isRunning else {
      throw NSError(domain: "FileInfraGUI", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "App exited during startup (\(process.terminationStatus))"])
    }
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                             kCGNullWindowID) as? [[String: Any]] ?? []
    let visible = windows.contains { window in
      guard (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == process.processIdentifier,
            (window[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
            let bounds = window[kCGWindowBounds as String] as? [String: Any],
            let width = bounds["Width"] as? NSNumber,
            let height = bounds["Height"] as? NSNumber else { return false }
      return width.doubleValue >= 360 && height.doubleValue >= 600
    }
    if visible {
      if let since = windowSince, Date().timeIntervalSince(since) >= 5 {
        print("macOS GUI verified: \(app.lastPathComponent) \(bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "unknown version"), visible window and process alive for five seconds")
        return
      }
      if windowSince == nil { windowSince = Date() }
    } else {
      windowSince = nil
    }
    Thread.sleep(forTimeInterval: 0.25)
  }
  throw NSError(domain: "FileInfraGUI", code: 2,
                userInfo: [NSLocalizedDescriptionKey: "No persistent app window within 25 seconds; run in a logged-in desktop session"])
}

var status: Int32 = 0
do {
  try verify()
} catch {
  fputs("ERROR: \(error.localizedDescription)\n", stderr)
  if let output = try? String(contentsOf: logURL, encoding: .utf8) { fputs(output, stderr) }
  status = 1
}
try? log.close()
try? FileManager.default.removeItem(at: temporary)
exit(status)
