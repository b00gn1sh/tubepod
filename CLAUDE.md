# tubepod Development Guidelines

Auto-generated from all feature plans. Last updated: 2026-01-21

## Active Technologies
- Swift 5.9+ + SwiftUI, WebKit (WKWebView), AppKit (NSWindow), AuthenticationServices (ASWebAuthenticationSession for OAuth) (002-ipod-interface)
- UserDefaults for preferences, Keychain for OAuth tokens, local JSON for video list persistence (up to 200 videos) (002-ipod-interface)
- Swift 5.9+ + SwiftUI, AppKit (NSWindow, NSScreen), WebKit (WKWebView, YouTube IFrame API) (003-video-player-polish)
- N/A (window state is transient, not persisted) (003-video-player-polish)
- Swift 5.9+ + SwiftUI, AuthenticationServices (ASWebAuthenticationSession), WebKit (WKWebView) (004-youtube-login)
- macOS Keychain (via existing KeychainService), UserDefaults for user profile (004-youtube-login)

- Swift 5.9+, SwiftUI + WebKit (WKWebView, WKUserContentController), AppKit (NSWindow management) (001-main-foundation)

## Project Structure

```text
TubePodPackage/
  Sources/TubePodFeature/
    Models/
      WindowConfig.swift      # WindowConstants, WindowMode, SnapEdge enums
      WindowMorphState.swift  # WindowMorphState, SnapZone, ControlsState structs
      Video.swift             # Video model
      AppState.swift          # App state management
    Services/
      WindowMorphService.swift  # Window morphing animations (list ↔ video)
      EdgeSnapService.swift     # Screen edge snapping detection
      PlaybackService.swift     # YouTube playback control
      WindowManager.swift       # Window configuration management
    Views/
      iPodContainerView.swift   # Main container view
      VideoPlayerView.swift     # YouTube video player
      Components/
        MinimalControlsView.swift  # Braun-style video controls
    AppDelegate.swift           # SnappableWindow + AppDelegate
TubePod/
  TubePodApp.swift
```

## Commands

```bash
# Build for macOS
xcodebuild -workspace TubePod.xcworkspace -scheme TubePod -destination 'platform=macOS' build

# Run the app
open /path/to/DerivedData/Build/Products/Debug/TubePod.app
```

## Code Style

Swift 5.9+, SwiftUI: Follow standard conventions
- Use @MainActor for UI-related services
- Use Combine publishers for state changes
- Prefer protocol-based design for services

## Recent Changes
- 004-youtube-login: Added Swift 5.9+ + SwiftUI, AuthenticationServices (ASWebAuthenticationSession), WebKit (WKWebView)
- 003-video-player-polish: Added Swift 5.9+ + SwiftUI, AppKit (NSWindow, NSScreen), WebKit (WKWebView, YouTube IFrame API)
- 002-ipod-interface: Added Swift 5.9+ + SwiftUI, WebKit (WKWebView), AppKit (NSWindow), AuthenticationServices (ASWebAuthenticationSession for OAuth)


<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->
