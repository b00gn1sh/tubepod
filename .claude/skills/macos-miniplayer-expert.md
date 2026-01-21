---
name: macos-miniplayer-expert
description: Expert guidance for building native macOS applications, particularly mini players and media apps. Use when developing macOS apps with SwiftUI or AppKit, implementing floating windows, handling media playback, integrating with system features like Now Playing, or building apps that feel native to macOS. Covers SwiftUI for Mac, AppKit integration, window management, keyboard shortcuts, and Apple Human Interface Guidelines.
---

# macOS Mini Player Expert

Expert guidance for building native macOS applications with focus on mini players and media apps.

## macOS vs iOS Development

Key differences from iOS:
- **Window management**: Multiple windows, resizing, floating panels
- **Menu bar**: Required `@main` app with `commands` modifier
- **Keyboard-first**: Every action should have a keyboard shortcut
- **Right-click context menus**: Expected throughout
- **System integration**: Now Playing, Dock, Notification Center
- **No touch**: Hover states matter, hit targets can be smaller

## Project Setup

### Minimum Deployment Target
- macOS 13 (Ventura) for modern SwiftUI features
- macOS 14 (Sonoma) if using latest APIs

### Capabilities Required
```
☑ App Sandbox
☑ Outgoing Connections (Client) - for YouTube API
☑ Keychain Access - for OAuth tokens (optional)
```

### Info.plist Essentials

```xml
<key>LSUIElement</key>
<true/>  <!-- Makes app an "agent" - no dock icon, useful for pure mini players -->

<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoadsInWebContent</key>
    <true/>  <!-- Required for WKWebView YouTube embeds -->
</dict>
```

## Window Types

### Mini Player Window

Use `NSPanel` (via AppKit) or SwiftUI window with modifiers:

```swift
Window("Mini Player", id: "miniplayer") {
    ContentView()
}
.windowStyle(.hiddenTitleBar)
.windowResizability(.contentSize)
.defaultPosition(.topTrailing)
.defaultSize(width: 320, height: 480)
```

For floating (always-on-top):
```swift
// In AppDelegate or WindowAccessor
window.level = .floating
window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
```

### Window Behaviors

| Behavior | Implementation |
|----------|---------------|
| Always on top | `window.level = .floating` |
| Click-through when inactive | `window.ignoresMouseEvents` toggle |
| Visible on all Spaces | `.canJoinAllSpaces` |
| Hide on deactivate | `window.hidesOnDeactivate = true` |
| No shadow | `window.hasShadow = false` |

## SwiftUI for Mac Patterns

### Custom Title Bar

```swift
.toolbar {
    ToolbarItem(placement: .navigation) {
        Button(action: goBack) {
            Image(systemName: "chevron.left")
        }
        .keyboardShortcut("[", modifiers: .command)
    }
}
.toolbarBackground(.hidden, for: .windowToolbar)
```

### List Selection (iPod Style)

```swift
List(selection: $selectedID) {
    ForEach(items) { item in
        HStack {
            Text(item.title)
            Spacer()
            Text(item.duration)
                .foregroundColor(.secondary)
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
        }
        .tag(item.id)
    }
}
.listStyle(.plain)
.scrollContentBackground(.hidden)
```

### Keyboard Navigation

```swift
.onKeyPress(.upArrow) { selectPrevious(); return .handled }
.onKeyPress(.downArrow) { selectNext(); return .handled }
.onKeyPress(.return) { activateSelection(); return .handled }
.onKeyPress(.escape) { navigateBack(); return .handled }
.onKeyPress(.space) { togglePlayPause(); return .handled }
```

Global shortcuts (works when app is background):
```swift
// Requires accessibility permissions
// Use MASShortcut or HotKey library for global hotkeys
```

## WKWebView for YouTube

### Setup

```swift
import WebKit

struct YouTubePlayerView: NSViewRepresentable {
    let videoID: String
    
    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        return webView
    }
    
    func updateNSView(_ webView: WKWebView, context: Context) {
        let embedURL = "https://www.youtube-nocookie.com/embed/\(videoID)?autoplay=1&playsinline=1&enablejsapi=1"
        webView.load(URLRequest(url: URL(string: embedURL)!))
    }
}
```

### JavaScript Bridge (Control Playback)

```swift
// Execute JS to control YouTube player
webView.evaluateJavaScript("document.querySelector('video').play()")
webView.evaluateJavaScript("document.querySelector('video').pause()")
webView.evaluateJavaScript("document.querySelector('video').currentTime")
```

## System Integration

### Now Playing Info Center

```swift
import MediaPlayer

func updateNowPlaying(title: String, artist: String, duration: Double) {
    var nowPlayingInfo = [String: Any]()
    nowPlayingInfo[MPMediaItemPropertyTitle] = title
    nowPlayingInfo[MPMediaItemPropertyArtist] = artist
    nowPlayingInfo[MPMediaItemPropertyPlaybackDuration] = duration
    nowPlayingInfo[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
    nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
    
    MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
}
```

### Media Key Handling

```swift
MPRemoteCommandCenter.shared().playCommand.addTarget { _ in
    play()
    return .success
}
MPRemoteCommandCenter.shared().pauseCommand.addTarget { _ in
    pause()
    return .success
}
```

### Dock Icon & Menu

```swift
// Dynamic dock menu
func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
    let menu = NSMenu()
    menu.addItem(NSMenuItem(title: "Now Playing: \(currentTrack)", action: nil, keyEquivalent: ""))
    menu.addItem(NSMenuItem.separator())
    menu.addItem(NSMenuItem(title: isPlaying ? "Pause" : "Play", action: #selector(togglePlay), keyEquivalent: ""))
    return menu
}
```

## Data Architecture

### YouTube API Client

```swift
actor YouTubeClient {
    private let apiKey: String
    private let session = URLSession.shared
    private var cache: [String: CachedVideo] = [:]
    
    func search(query: String) async throws -> [Video] {
        // Debounce, cache, handle quota
    }
    
    func getVideoDetails(ids: [String]) async throws -> [Video] {
        // Batch requests, cache results
    }
}
```

### Local Storage

```swift
// UserDefaults for preferences
@AppStorage("volume") var volume: Double = 1.0
@AppStorage("recentVideoIDs") var recentIDs: [String] = []

// Keychain for OAuth tokens (use KeychainAccess library)
```

## App Lifecycle

### Menu Bar App Pattern

```swift
@main
struct TubePodiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Window("TubePod", id: "main") {
            ContentView()
        }
        .commands {
            CommandGroup(replacing: .newItem) { }  // Remove File > New
            CommandMenu("Playback") {
                Button("Play/Pause") { togglePlay() }
                    .keyboardShortcut(.space, modifiers: [])
            }
        }
        
        MenuBarExtra("TubePod", systemImage: "play.circle") {
            MenuBarView()
        }
        .menuBarExtraStyle(.window)
    }
}
```

### AppDelegate for AppKit Needs

```swift
class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure window level, register hotkeys
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Show window when dock icon clicked
        return true
    }
}
```

## Distribution

### App Store
- Requires sandbox
- YouTube API key must not be hardcoded (use CloudKit or user-provided)
- Review carefully for YouTube ToS compliance

### Direct Distribution (Notarized)
- Sign with Developer ID
- Notarize with `xcrun notarytool`
- Staple: `xcrun stapler staple App.app`
- Distribute as `.dmg` or `.zip`

## Performance

- **Lazy loading**: Don't fetch all thumbnails at once
- **Image caching**: Use NSCache for thumbnails
- **Debounce search**: 300ms delay after typing stops
- **Prefetch**: Load next page while user scrolls
- **Memory**: WKWebView can be heavy; consider reusing single instance
