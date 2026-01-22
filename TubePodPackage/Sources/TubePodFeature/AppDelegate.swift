import AppKit
import SwiftUI

/// App delegate that creates a fixed-size iPod window using AppKit.
@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    public var window: NSWindow!

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Disable window state restoration
        NSWindow.allowsAutomaticWindowTabbing = false
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")

        // Close any SwiftUI-created windows
        for window in NSApplication.shared.windows {
            window.close()
        }

        // Create our own fixed-size window
        createMainWindow()
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func createMainWindow() {
        let fixedSize = WindowConfig.mainSize

        // Create borderless window for exact size control
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: fixedSize.width, height: fixedSize.height),
            styleMask: [.borderless, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        // Configure window
        window.title = "TubePod"
        window.isMovableByWindowBackground = true  // Allow dragging anywhere
        window.isReleasedWhenClosed = false
        window.backgroundColor = .clear
        window.hasShadow = true

        // Set exact window frame size
        window.minSize = fixedSize
        window.maxSize = fixedSize
        window.center()

        // Host the SwiftUI view with rounded corners
        let contentView = iPodContainerView()
            .environmentObject(AppState.shared)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.frame = NSRect(origin: .zero, size: fixedSize)
        window.contentView = hostingView

        // Show the window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
