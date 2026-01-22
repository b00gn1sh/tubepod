import SwiftUI
import TubePodFeature

@main
struct TubePodApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState.shared

    var body: some Scene {
        // Main window is created by AppDelegate using AppKit for precise size control
        // Only Settings scene here to avoid SwiftUI creating a main window
        Settings {
            PreferencesView()
                .environmentObject(appState)
        }
        .commands {
            PlaybackCommands()
            NavigationCommands()
            FeedCommands()
        }
    }
}

// MARK: - Playback Commands

struct PlaybackCommands: Commands {
    var body: some Commands {
        CommandMenu("Playback") {
            Button("Play/Pause") {
                NotificationCenter.default.post(name: .togglePlayPause, object: nil)
            }
            .keyboardShortcut(.space, modifiers: [])

            Divider()

            Button("Seek Forward 10s") {
                NotificationCenter.default.post(name: .seekForward, object: nil)
            }
            .keyboardShortcut(.rightArrow, modifiers: [])

            Button("Seek Backward 10s") {
                NotificationCenter.default.post(name: .seekBackward, object: nil)
            }
            .keyboardShortcut(.leftArrow, modifiers: [])

            Divider()

            Button("Volume Up") {
                NotificationCenter.default.post(name: .volumeUp, object: nil)
            }
            .keyboardShortcut(.upArrow, modifiers: [])

            Button("Volume Down") {
                NotificationCenter.default.post(name: .volumeDown, object: nil)
            }
            .keyboardShortcut(.downArrow, modifiers: [])
        }
    }
}

// MARK: - Navigation Commands

struct NavigationCommands: Commands {
    var body: some Commands {
        CommandMenu("Navigate") {
            Button("Home") {
                Task { @MainActor in
                    AppState.shared.navigateToHome()
                }
            }
            .keyboardShortcut("h", modifiers: .command)

            Button("Subscriptions") {
                Task { @MainActor in
                    AppState.shared.navigateToSubscriptions()
                }
            }
            .keyboardShortcut("s", modifiers: .command)

            Button("History") {
                Task { @MainActor in
                    AppState.shared.navigateToHistory()
                }
            }
            .keyboardShortcut("y", modifiers: .command)

            Divider()

            Button("Toggle Mini Player") {
                Task { @MainActor in
                    AppState.shared.toggleMiniPlayer()
                }
            }
            .keyboardShortcut("m", modifiers: .command)
        }
    }
}

// MARK: - Feed Commands (T050)

struct FeedCommands: Commands {
    var body: some Commands {
        CommandMenu("Feed") {
            Button("Trending") {
                Task { @MainActor in
                    AppState.shared.selectedFeedType = .trending
                }
            }
            .keyboardShortcut("1", modifiers: .command)

            Button("Subscriptions") {
                Task { @MainActor in
                    // Only switch if signed in
                    if AuthService.shared.authState.isSignedIn {
                        AppState.shared.selectedFeedType = .subscriptions
                    }
                }
            }
            .keyboardShortcut("2", modifiers: .command)
        }
    }
}

// Notification names are defined in TubePodFeature.NotificationNames
