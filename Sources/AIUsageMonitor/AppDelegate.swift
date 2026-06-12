import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var usageManager: UsageManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide from Dock and App Switcher
        NSApp.setActivationPolicy(.accessory)

        let manager = UsageManager()
        usageManager = manager
        statusBarController = StatusBarController(usageManager: manager)
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusBarController = nil
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        // Clicking dock icon (if ever shown) does nothing; popover opens from tray
        return false
    }
}
