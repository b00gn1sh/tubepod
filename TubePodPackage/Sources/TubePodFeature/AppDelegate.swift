import AppKit
import SwiftUI
import Combine

// MARK: - Snappable Window

/// Custom NSWindow subclass that supports edge snapping and window morphing
@MainActor
public final class SnappableWindow: NSWindow {
    /// Service for window morphing animations
    public var morphService: WindowMorphService?

    /// Service for edge snap detection
    public var snapService: EdgeSnapService?

    /// Current window mode (list or video)
    public var currentMode: WindowMode = .list

    /// Track if we're being dragged
    private var isDragging = false

    public override func mouseDown(with event: NSEvent) {
        isDragging = true
        super.mouseDown(with: event)
    }

    public override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)

        // Check for snap on drag release
        if isDragging, let snapService = snapService {
            if let zone = snapService.detectSnapZone(for: frame) {
                snapService.snapToEdge(zone.edge, window: self, windowMode: currentMode)
            } else {
                snapService.detach()
            }
        }
        isDragging = false
    }

    /// Update window size constraints for the current mode
    public func updateSizeConstraints(for mode: WindowMode) {
        let size = mode.size
        minSize = size
        maxSize = size
        currentMode = mode
    }
}

// MARK: - App Delegate

/// App delegate that creates a fixed-size iPod window using AppKit.
@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    public var window: SnappableWindow!

    /// Window morph service instance
    public var morphService: WindowMorphService!

    /// Edge snap service instance
    public var snapService: EdgeSnapService!

    /// Shared instance for access from views
    public static var shared: AppDelegate?

    /// Observer for display configuration changes
    private var screenChangeObserver: NSObjectProtocol?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self

        // Disable window state restoration
        NSWindow.allowsAutomaticWindowTabbing = false
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")

        // Close any SwiftUI-created windows
        for window in NSApplication.shared.windows {
            window.close()
        }

        // Initialize services
        morphService = WindowMorphService()
        snapService = EdgeSnapService()

        // Create our own fixed-size window
        createMainWindow()

        // Observe display configuration changes
        observeDisplayChanges()

        // Restore authentication session from Keychain (T024)
        Task {
            await AuthService.shared.restoreSession()
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        // Clean up observer
        if let observer = screenChangeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func createMainWindow() {
        let fixedSize = WindowConstants.listSize

        // Create borderless snappable window for exact size control
        window = SnappableWindow(
            contentRect: NSRect(x: 0, y: 0, width: fixedSize.width, height: fixedSize.height),
            styleMask: [.borderless, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        // Connect services to window
        window.morphService = morphService
        window.snapService = snapService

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

        // Initialize snap zones for current screen
        if let screen = NSScreen.main {
            snapService.updateSnapZones(for: screen)
        }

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

    // MARK: - Public Methods for View Integration

    /// Morph the window to video mode
    public func morphToVideo(completion: (() -> Void)? = nil) {
        morphService.morphToVideo(
            window: window,
            snapEdge: snapService.currentSnapEdge,
            completion: completion
        )
    }

    /// Morph the window back to list mode
    public func morphToList(completion: (() -> Void)? = nil) {
        morphService.morphToList(
            window: window,
            snapEdge: snapService.currentSnapEdge,
            completion: completion
        )
    }

    // MARK: - Display Configuration Changes

    private func observeDisplayChanges() {
        screenChangeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleDisplayConfigurationChange()
            }
        }
    }

    private func handleDisplayConfigurationChange() {
        guard let screen = NSScreen.main else { return }

        // Update snap zones for the new screen configuration
        snapService.updateSnapZones(for: screen)

        // If window is off-screen, move it to the primary display
        let visibleFrame = screen.visibleFrame
        let windowFrame = window.frame

        if !visibleFrame.intersects(windowFrame) {
            // Window is completely off-screen, center it on primary display
            let newOrigin = CGPoint(
                x: visibleFrame.midX - windowFrame.width / 2,
                y: visibleFrame.midY - windowFrame.height / 2
            )
            window.setFrameOrigin(newOrigin)
            snapService.detach()
        } else if !visibleFrame.contains(windowFrame) {
            // Window is partially off-screen, constrain it
            var newFrame = windowFrame
            if newFrame.minX < visibleFrame.minX {
                newFrame.origin.x = visibleFrame.minX
            }
            if newFrame.maxX > visibleFrame.maxX {
                newFrame.origin.x = visibleFrame.maxX - newFrame.width
            }
            if newFrame.minY < visibleFrame.minY {
                newFrame.origin.y = visibleFrame.minY
            }
            if newFrame.maxY > visibleFrame.maxY {
                newFrame.origin.y = visibleFrame.maxY - newFrame.height
            }
            window.setFrame(newFrame, display: true)
        }
    }
}
