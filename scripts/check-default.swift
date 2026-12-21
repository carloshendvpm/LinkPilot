import AppKit
import Foundation

// Read-only integration check against the same Launch Services lookup the app
// uses. Run after using the app's button or the macOS default-browser setting.
let expected = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : NSHomeDirectory() + "/Applications/LinkPilot.app").standardizedFileURL
var failures = 0
for scheme in ["http", "https"] {
    let handler = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "\(scheme)://example.com")!)
    let actual = handler?.standardizedFileURL.path ?? "none"
    let bundleURL = Bundle(url: expected)?.bundleURL ?? expected
    let matches = handler?.standardizedFileURL == bundleURL.standardizedFileURL
    print("\(matches ? "PASS" : "FAIL") \(scheme): \(actual)")
    if !matches, let handler {
        print("  handler URL: \(handler.absoluteString)")
        print("  bundle URL:  \(bundleURL.absoluteString)")
    }
    if !matches { failures += 1 }
}
if failures > 0 { exit(1) }
