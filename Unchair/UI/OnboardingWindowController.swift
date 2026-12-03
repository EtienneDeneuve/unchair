import AppKit
import SwiftUI

/// First-run window for LSUIElement agents — same pattern as Settings / Today.
@MainActor
final class OnboardingWindowController: NSObject, NSWindowDelegate {
    static let shared = OnboardingWindowController()

    private var window: NSWindow?
    private weak var shell: MenuBarShell?

    func show(shell: MenuBarShell) {
        self.shell = shell
        // Accessory / LSUIElement agents must go regular before a window can key.
        NSApp.setActivationPolicy(.regular)

        let hosting = NSHostingController(rootView: OnboardingView(shell: shell))
        if window == nil {
            let window = NSWindow(contentViewController: hosting)
            window.title = "Welcome to Unchair"
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 520, height: 560))
            window.contentMinSize = NSSize(width: 480, height: 420)
            window.center()
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.standardWindowButton(.zoomButton)?.isEnabled = false
            // First-run must land on the active Space even if another app is focused.
            window.collectionBehavior.insert(.moveToActiveSpace)
            self.window = window
        } else {
            window?.contentViewController = hosting
            window?.setContentSize(NSSize(width: 520, height: 560))
        }

        if let hosting = window?.contentViewController as? NSHostingController<OnboardingView> {
            let fitting = hosting.sizeThatFits(in: NSSize(width: 520, height: 2000))
            let height = min(720, max(fitting.height, 1))
            window?.setContentSize(NSSize(width: 520, height: height))
        }

        bringToForeground()
        // Second kick after the run loop turns — launch-time activate often no-ops for agents.
        DispatchQueue.main.async { [weak self] in
            self?.bringToForeground()
        }
    }

    private func bringToForeground() {
        guard let window else { return }
        NSApp.setActivationPolicy(.regular)
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        NSRunningApplication.current.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
    }

    func close() {
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        // Closing without finishing still leaves onboarding incomplete so it returns next launch.
        restoreAccessoryPolicyIfIdle()
    }

    static var isVisible: Bool {
        NSApp.windows.contains { $0.title == "Welcome to Unchair" && $0.isVisible }
    }
}
