// SPDX-License-Identifier: GPL-3.0-only
// Simulator-only host for the production editor. No access transport is linked.
import Foundation
import SwiftUI

@main
@MainActor
struct KeypadUIHarnessApp: App {
    private let style = ProcessInfo.processInfo.environment["KEYPAD_UI_STYLE"] ?? "light"

    var body: some Scene {
        WindowGroup {
            NavigationStack { LockScreenTool() }
                .tint(.blue)
                .preferredColorScheme(style == "dark" ? .dark : .light)
                .safeAreaInset(edge: .bottom) {
                    Text("UI test harness · System access unavailable")
                        .font(.caption2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(.regularMaterial)
                        .accessibilityIdentifier("keypad-ui-harness")
                }
        }
    }
}

/// Only these names satisfy the production store's references in this target.
/// Both calls always fail before reading or writing a system path.
enum Hotd0g {
    static func grant(_ path: String) throws { throw HarnessError.nativeAccess }
    static func write(_ path: String, _ data: Data) throws { throw HarnessError.nativeAccess }
}

private enum HarnessError: LocalizedError {
    case nativeAccess
    var errorDescription: String? { "System access is unavailable in the simulator UI harness." }
}
