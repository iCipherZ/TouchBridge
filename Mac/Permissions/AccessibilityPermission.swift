import AppKit
import ApplicationServices
import Foundation

enum AccessibilityPermission {
    /// Returns whether the process is trusted to post synthetic input events.
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Opens System Settings to the Accessibility privacy pane.
    /// Prefer this over repeatedly calling the AX prompt API, which feels like a loop.
    static func openSystemSettings() {
        let urls = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
        ]
        for raw in urls {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    /// Shows the system trust prompt at most when the user explicitly asks.
    @discardableResult
    static func requestPrompt() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static let explanation =
        """
        macOS must trust this exact TouchBridge Mac binary to move the pointer. \
        If Settings already shows it enabled but this app still says required: remove TouchBridgeMac from the Accessibility list, click “Grant in System Settings”, turn it On, then quit and reopen this app. \
        Use the copy in /Applications when possible so rebuilds don’t break the grant.
        """
}
