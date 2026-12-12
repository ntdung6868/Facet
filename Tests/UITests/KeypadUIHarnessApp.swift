// SPDX-License-Identifier: GPL-3.0-only
// Simulator-only host for the production editor. No access transport is linked.
// Automatic inspection uses synthetic in-memory images so the enabled Apply
// control can be reviewed. Tests never tap Apply; the fixture writer throws.
import Foundation
import SwiftUI
import UIKit

#if !targetEnvironment(simulator)
#error("KeypadUIHarness must only be built for an iOS Simulator.")
#endif

@main
@MainActor
struct KeypadUIHarnessApp: App {
    private let style = ProcessInfo.processInfo.environment["KEYPAD_UI_STYLE"] ?? "light"
    private let keypadStore: KeypadThemeStore

    init() {
        let backupDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KeypadUIHarness/UnusedBackups", isDirectory: true)
        let failFirstCheck = ProcessInfo.processInfo.environment["KEYPAD_UI_INSPECTION"] == "fail-once"
        keypadStore = KeypadThemeStore(io: PreviewOnlyKeypadIO(failFirstCheck: failFirstCheck),
                                      backupDirectory: backupDirectory)
    }

    var body: some Scene {
        WindowGroup {
            // Keep the fixture disclaimer outside the editor's layout bounds.
            // A safeAreaInset on NavigationStack left the Form full-screen and
            // covered the last row even after scrolling all the way to the end.
            VStack(spacing: 0) {
                NavigationStack { LockScreenTool(keypadStore: keypadStore) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                Text("UI fixture · System access unavailable")
                    .font(.caption2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .fixedSize(horizontal: false, vertical: true)
                    .background(.regularMaterial)
                    .accessibilityIdentifier("keypad-ui-harness")
            }
            .tint(.blue)
            .preferredColorScheme(style == "dark" ? .dark : .light)
        }
    }
}

/// All paths below are dictionary keys, never filesystem operations. This uses
/// the production store's normal inspection and readiness checks with ten valid
/// PNGs. It cannot read, create, truncate or overwrite a device cache file.
private final class PreviewOnlyKeypadIO: KeypadThemeIO {
    private static let directory = "/private/var/mobile/Library/Caches/TelephonyUI-10"
    private let files: [String: Data]
    private let inspectionLock = NSLock()
    private var remainingFailures: Int

    @MainActor init(failFirstCheck: Bool) {
        remainingFailures = failFirstCheck ? 1 : 0
        var images: [String: Data] = [:]
        let size = CGSize(width: 32, height: 32)
        let renderer = UIGraphicsImageRenderer(size: size)
        for digit in 0...9 {
            let bytes = renderer.pngData { context in
                UIColor(red: CGFloat(20 * digit) / 255,
                        green: CGFloat(220 - 20 * digit) / 255,
                        blue: CGFloat(144) / 255, alpha: 1).setFill()
                context.fill(CGRect(origin: .zero, size: size))
            }
            images[Self.directory + "/other-\(digit)---white.png"] = bytes
        }
        files = images
    }

    func prepareAccess() throws {
        inspectionLock.lock()
        defer { inspectionLock.unlock() }
        if remainingFailures > 0 {
            remainingFailures -= 1
            throw HarnessError.inspection
        }
    }

    func node(at path: String) throws -> KeypadThemeNode? {
        if path == Self.directory { return KeypadThemeNode(kind: .directory, size: 0) }
        guard let bytes = files[path] else { return nil }
        return KeypadThemeNode(kind: .regularFile, size: bytes.count)
    }

    func children(of path: String, limit: Int) throws -> [String] {
        guard path == Self.directory, files.count <= limit else { throw HarnessError.fixture }
        return files.keys.map { ($0 as NSString).lastPathComponent }.sorted()
    }

    func read(_ path: String, limit: Int) throws -> Data {
        guard let bytes = files[path], bytes.count <= limit else { throw HarnessError.fixture }
        return bytes
    }

    func writeExisting(_ path: String, data: Data) throws { throw HarnessError.nativeAccess }
}

/// Only these names satisfy the production store's references in this target.
/// Both calls always fail before reading or writing a system path.
enum Hotd0g {
    static func grant(_ path: String) throws { throw HarnessError.nativeAccess }
    static func write(_ path: String, _ data: Data) throws { throw HarnessError.nativeAccess }
}

private enum HarnessError: LocalizedError {
    case nativeAccess, fixture, inspection
    var errorDescription: String? {
        switch self {
        case .nativeAccess: return "System access is unavailable in the simulator UI harness."
        case .fixture: return "The in-memory preview fixture is unavailable."
        case .inspection: return "Synthetic keypad inspection failed. Retry can check the in-memory fixture."
        }
    }
}
