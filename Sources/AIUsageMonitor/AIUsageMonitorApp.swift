import SwiftUI

@main
struct AIUsageMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No windows — everything lives in the status bar popover.
        // The Settings scene is needed so macOS doesn't quit when the last window closes.
        Settings {
            EmptyView()
        }
    }
}
