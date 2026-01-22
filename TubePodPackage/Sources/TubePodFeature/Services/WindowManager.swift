import AppKit
import SwiftUI

/// Manages window configuration for main window and mini-player.
@MainActor
public final class WindowManager {
    /// Shared singleton instance
    public static let shared = WindowManager()

    private var miniPlayerWindow: NSWindow?
    private var windowObservers: [NSObjectProtocol] = []

    private init() {}

    // MARK: - Mini Player

    /// Configures a window as a floating mini-player
    public func configureMiniPlayer(_ window: NSWindow) {
        miniPlayerWindow = window

        // Set window level to float above other windows
        window.level = .floating

        // Allow window to appear on all spaces and alongside fullscreen apps
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // Make borderless but resizable
        window.styleMask = [.borderless, .resizable]
        window.isMovableByWindowBackground = true
        window.hasShadow = true

        // Set minimum size for YouTube ToS compliance
        window.minSize = NSSize(
            width: WindowConfig.miniPlayerMinSize.width,
            height: WindowConfig.miniPlayerMinSize.height
        )

        // Restore position from preferences
        let config = PreferencesManager.shared.loadMiniPlayerConfig() ?? .defaultMiniPlayer
        window.setFrame(NSRect(
            x: config.frame.origin.x,
            y: config.frame.origin.y,
            width: max(config.frame.width, WindowConfig.miniPlayerMinSize.width),
            height: max(config.frame.height, WindowConfig.miniPlayerMinSize.height)
        ), display: true)

        // Observe window move/resize
        observeWindowChanges(window, isMainWindow: false)
    }

    /// Toggles the mini-player's floating mode
    public func toggleMiniPlayerFloating() {
        guard let window = miniPlayerWindow else { return }

        if window.level == .floating {
            window.level = .normal
        } else {
            window.level = .floating
        }

        // Update AppState
        AppState.shared.miniPlayerConfig?.isFloating = (window.level == .floating)
    }

    /// Shows or hides the mini-player window
    public func setMiniPlayerVisible(_ visible: Bool) {
        guard let window = miniPlayerWindow else { return }

        if visible {
            window.makeKeyAndOrderFront(nil)
        } else {
            window.orderOut(nil)
        }

        AppState.shared.miniPlayerConfig?.isVisible = visible
    }

    // MARK: - Window Observation

    private func observeWindowChanges(_ window: NSWindow, isMainWindow: Bool) {
        let moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: window,
            queue: .main
        ) { [weak self] notification in
            guard let window = notification.object as? NSWindow else { return }
            self?.saveWindowConfig(window, isMainWindow: isMainWindow)
        }

        let resizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification,
            object: window,
            queue: .main
        ) { [weak self] notification in
            guard let window = notification.object as? NSWindow else { return }
            self?.saveWindowConfig(window, isMainWindow: isMainWindow)
        }

        windowObservers.append(contentsOf: [moveObserver, resizeObserver])
    }

    nonisolated private func saveWindowConfig(_ window: NSWindow, isMainWindow: Bool) {
        let frame = window.frame
        let isFloating = window.level == .floating
        let isVisible = window.isVisible

        Task { @MainActor in
            let config = WindowConfig(
                frame: CGRect(
                    x: frame.origin.x,
                    y: frame.origin.y,
                    width: frame.width,
                    height: frame.height
                ),
                isFloating: isFloating,
                isVisible: isVisible
            )

            if isMainWindow {
                AppState.shared.mainWindowConfig = config
            } else {
                AppState.shared.miniPlayerConfig = config
            }
        }
    }
}
