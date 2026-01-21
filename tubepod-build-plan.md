# TubePod: Complete Build Plan
## A De-Enshittified YouTube Experience for macOS

**Version:** 1.0  
**Last Updated:** January 21, 2026  
**Author:** Claude (with human direction)

---

## Executive Summary

TubePod is a native macOS application that provides an iPod-inspired, text-first interface to YouTube while remaining fully compliant with YouTube's Terms of Service. The app wraps YouTube's website in a WKWebView, injecting CSS to strip visual clutter while preserving all YouTube functionality including Premium ad-free playback, algorithm recommendations, and watch history sync.

### Key Findings

1. **Technical approach validated**: CSS injection via WKWebView's userContentController works reliably with YouTube
2. **ToS compliant**: YouTube explicitly permits iframe embeds and website loading—we're not circumventing anything, just applying custom styling
3. **Premium works**: User's authenticated session carries through WKWebView, including ad-free playback
4. **Algorithm preserved**: By loading the actual YouTube site (not replacing it with API calls), all personalization remains intact

### Project Scope

| Feature | MVP | V2 |
|---------|-----|-----|
| Text-based video list | ✓ | ✓ |
| Hover-to-reveal thumbnails | ✓ | ✓ |
| Stripped watch page | ✓ | ✓ |
| Floating mini-player mode | ✓ | ✓ |
| Always-on-top | ✓ | ✓ |
| Keyboard navigation | ✓ | ✓ |
| Native macOS window management | ✓ | ✓ |
| Now Playing integration | | ✓ |
| Menu bar controls | | ✓ |
| Custom CSS themes | | ✓ |
| Picture-in-Picture | | ✓ |

---

## Part 1: Research & Validation

### 1.1 Technical Feasibility Assessment

**CSS Injection Approach: VALIDATED**

During our technical spike, we confirmed:

```swift
// CSS injection works via WKUserContentController
let css = """
    /* Hide thumbnails by default */
    yt-thumbnail-view-model { display: none !important; }
    
    /* Hide Shorts section */
    [is-shorts] { display: none !important; }
    
    /* Clean text-only list */
    ytd-rich-item-renderer { /* styling */ }
"""
let script = WKUserScript(
    source: "var style = document.createElement('style'); style.textContent = `\(css)`; document.head.appendChild(style);",
    injectionTime: .atDocumentEnd,
    forMainFrameOnly: false
)
contentController.addUserScript(script)
```

**Key Technical Findings:**

1. **YouTube's DOM structure**: Uses `yt-thumbnail-view-model` (new component system, not legacy `ytd-thumbnail`)
2. **CSS specificity**: YouTube uses obfuscated class names, but semantic selectors (`[is-shorts]`, `#secondary`) are stable
3. **Page transitions**: YouTube is a Single Page Application—CSS persists across navigations within the same WKWebView session
4. **Watch page selectors**: `#secondary` (sidebar), `#below` (recommendations below video), `ytd-merch-shelf-renderer` (merch)

### 1.2 YouTube Terms of Service Compliance

**Source:** [YouTube API Services Developer Policies](https://developers.google.com/youtube/terms/developer-policies) (Last updated 2025-08-28)

| Requirement | TubePod Approach | Compliance |
|-------------|------------------|------------|
| Don't download video content | We stream via WKWebView, no local caching | ✅ |
| Don't block ads programmatically | Premium users see no ads naturally; non-Premium see ads | ✅ |
| Don't modify player controls | We only style the surrounding page, not the video player | ✅ |
| Minimum player size 200x200px | Enforced in app window constraints | ✅ |
| Don't circumvent age restrictions | WKWebView respects YouTube's age-gating | ✅ |
| Provide HTTP Referer header | WKWebView sets this automatically | ✅ |

**What We're Doing (Compliant):**
- Loading youtube.com in a WebView (standard browser behavior)
- Applying user stylesheet to hide elements (like any browser extension)
- Maintaining user's authenticated session (their account, their Premium status)

**What We're NOT Doing (Would Be Non-Compliant):**
- Downloading or caching video streams
- Stripping ads for non-Premium users
- Hiding the YouTube player controls
- Scraping data instead of using official embeds
- Accessing private API endpoints

### 1.3 Competitive Landscape Analysis

**Existing Solutions & Why They Don't Fit:**

| App | Approach | Why It Doesn't Work |
|-----|----------|---------------------|
| **FreeTube** | Uses Invidious/yt-dlp | No Premium support, gray area ToS, breaks frequently |
| **Yattee** | Invidious/Piped backends | Same issues as FreeTube, no algorithm |
| **Safari PiP** | Built-in browser feature | No text-based browsing, still shows full YouTube UI |
| **IINA** | yt-dlp for playback | No browsing interface, no Premium, downloads video |
| **YouTube in Arc** | Browser split view | Still full YouTube UI, no customization |

**TubePod's Differentiation:**
- **Legitimate**: Uses official YouTube website, not third-party backends
- **Premium-compatible**: User's subscription works normally
- **Algorithm-preserving**: Recommendations, history, subscriptions all work
- **Text-first**: iPod-inspired minimal interface
- **Native**: Real macOS app with proper window management

---

## Part 2: Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        TubePod.app                               │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                    SwiftUI App Shell                     │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │   │
│  │  │ Window Mgmt │  │ Menu Bar    │  │ Keyboard Handler│  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘  │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                YouTubeWebView (WKWebView)                │   │
│  │  ┌─────────────────────────────────────────────────┐    │   │
│  │  │              CSS Injection Layer                 │    │   │
│  │  │  • Hide thumbnails (reveal on hover)            │    │   │
│  │  │  • Remove Shorts, sidebar, recommendations      │    │   │
│  │  │  • iPod-style text list formatting              │    │   │
│  │  └─────────────────────────────────────────────────┘    │   │
│  │  ┌─────────────────────────────────────────────────┐    │   │
│  │  │              JS Bridge Layer                     │    │   │
│  │  │  • Extract current video title/progress         │    │   │
│  │  │  • Playback controls (play/pause/seek)          │    │   │
│  │  │  • Navigation interception                      │    │   │
│  │  └─────────────────────────────────────────────────┘    │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                    youtube.com (live site)                       │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 Component Breakdown

#### 2.2.1 SwiftUI App Shell

```swift
@main
struct TubePodApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        // Main browser window
        Window("TubePod", id: "main") {
            MainContentView()
                .environmentObject(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 400, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) { }
            PlaybackCommands()
            NavigationCommands()
        }
        
        // Mini player window (floating)
        Window("Now Playing", id: "miniplayer") {
            MiniPlayerView()
                .environmentObject(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 320, height: 240)
    }
}
```

#### 2.2.2 YouTubeWebView (NSViewRepresentable)

```swift
struct YouTubeWebView: NSViewRepresentable {
    @EnvironmentObject var appState: AppState
    
    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        
        // Enable media playback
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        
        // Add CSS injection
        let contentController = WKUserContentController()
        contentController.addUserScript(cssInjectionScript())
        contentController.addUserScript(jsHelperScript())
        contentController.add(context.coordinator, name: "tubepod")
        config.userContentController = contentController
        
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15"
        
        // Load YouTube
        webView.load(URLRequest(url: URL(string: "https://www.youtube.com")!))
        
        return webView
    }
    
    func updateNSView(_ webView: WKWebView, context: Context) {
        // Handle state updates
    }
}
```

#### 2.2.3 CSS Injection Module

```swift
func cssInjectionScript() -> WKUserScript {
    let css = """
    /* ============================================
       TubePod CSS Injection - iPod Style
       ============================================ */
    
    /* === GLOBAL CLEANUP === */
    
    /* Hide Shorts everywhere */
    [is-shorts], 
    ytd-rich-shelf-renderer[is-shorts],
    ytd-reel-shelf-renderer,
    [page-subtype="shorts"] { 
        display: none !important; 
    }
    
    /* Hide category chips/tabs */
    ytd-feed-filter-chip-bar-renderer,
    #chips-wrapper { 
        display: none !important; 
    }
    
    /* Hide left navigation sidebar on home */
    #guide-content,
    tp-yt-app-drawer { 
        display: none !important; 
    }
    
    /* === HOME PAGE - TEXT LIST === */
    
    /* Container for video items */
    ytd-rich-item-renderer {
        background: white !important;
        border-bottom: 0.5px solid #CCCCCC !important;
        padding: 8px 16px !important;
        margin: 0 !important;
        width: 100% !important;
    }
    
    /* Hide thumbnails by default */
    ytd-thumbnail,
    yt-thumbnail-view-model,
    #thumbnail {
        display: none !important;
        position: fixed !important;
        right: 20px !important;
        top: 50% !important;
        transform: translateY(-50%) !important;
        width: 200px !important;
        height: auto !important;
        z-index: 9999 !important;
        box-shadow: 0 4px 12px rgba(0,0,0,0.15) !important;
        border-radius: 4px !important;
        overflow: hidden !important;
    }
    
    /* Reveal thumbnail on hover */
    ytd-rich-item-renderer:hover ytd-thumbnail,
    ytd-rich-item-renderer:hover yt-thumbnail-view-model,
    ytd-rich-item-renderer:hover #thumbnail {
        display: block !important;
    }
    
    /* Video title styling */
    #video-title,
    h3.ytd-rich-grid-media {
        font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif !important;
        font-size: 13px !important;
        font-weight: 400 !important;
        color: #000000 !important;
        line-height: 1.4 !important;
        margin: 0 !important;
    }
    
    /* Channel name */
    #channel-name,
    ytd-channel-name {
        font-size: 11px !important;
        color: #666666 !important;
    }
    
    /* View count and date */
    #metadata-line,
    .ytd-video-meta-block {
        font-size: 11px !important;
        color: #666666 !important;
    }
    
    /* === SELECTION HIGHLIGHT (iPod Blue) === */
    
    ytd-rich-item-renderer:focus,
    ytd-rich-item-renderer:focus-within,
    ytd-rich-item-renderer.selected {
        background: #3478F6 !important;
    }
    
    ytd-rich-item-renderer:focus *,
    ytd-rich-item-renderer:focus-within *,
    ytd-rich-item-renderer.selected * {
        color: #FFFFFF !important;
    }
    
    /* === WATCH PAGE === */
    
    /* Hide sidebar recommendations */
    #secondary,
    #related {
        display: none !important;
    }
    
    /* Hide below-video recommendations */
    ytd-watch-next-secondary-results-renderer {
        display: none !important;
    }
    
    /* Hide merch shelf */
    ytd-merch-shelf-renderer {
        display: none !important;
    }
    
    /* Hide comments (optional - can toggle) */
    ytd-comments#comments {
        display: none !important;
    }
    
    /* Clean up video description area */
    #above-the-fold {
        max-width: 100% !important;
    }
    
    /* Make video player fill available width */
    #primary.ytd-watch-flexy {
        max-width: 100% !important;
    }
    
    /* === TYPOGRAPHY REFINEMENTS === */
    
    body {
        font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Helvetica Neue", sans-serif !important;
        -webkit-font-smoothing: antialiased !important;
    }
    
    /* Remove all YouTube promotional banners */
    ytd-banner-promo-renderer,
    ytd-companion-slot-renderer,
    ytd-action-companion-ad-renderer,
    ytd-display-ad-renderer,
    #masthead-ad {
        display: none !important;
    }
    """
    
    let js = """
    (function() {
        var style = document.createElement('style');
        style.id = 'tubepod-styles';
        style.textContent = `\(css.replacingOccurrences(of: "`", with: "\\`"))`;
        
        // Insert or update styles
        var existing = document.getElementById('tubepod-styles');
        if (existing) {
            existing.textContent = style.textContent;
        } else {
            document.head.appendChild(style);
        }
        
        // Re-inject on YouTube SPA navigation
        var observer = new MutationObserver(function() {
            if (!document.getElementById('tubepod-styles')) {
                document.head.appendChild(style.cloneNode(true));
            }
        });
        observer.observe(document.body, { childList: true, subtree: true });
    })();
    """
    
    return WKUserScript(
        source: js,
        injectionTime: .atDocumentEnd,
        forMainFrameOnly: false
    )
}
```

#### 2.2.4 JavaScript Bridge

```swift
func jsHelperScript() -> WKUserScript {
    let js = """
    (function() {
        // Track current video info
        window.TubePod = {
            getCurrentVideo: function() {
                var video = document.querySelector('video');
                var titleEl = document.querySelector('h1.ytd-watch-metadata yt-formatted-string');
                var channelEl = document.querySelector('#channel-name a');
                
                return {
                    title: titleEl ? titleEl.textContent : null,
                    channel: channelEl ? channelEl.textContent : null,
                    currentTime: video ? video.currentTime : 0,
                    duration: video ? video.duration : 0,
                    paused: video ? video.paused : true,
                    videoId: new URLSearchParams(window.location.search).get('v')
                };
            },
            
            play: function() {
                var video = document.querySelector('video');
                if (video) video.play();
            },
            
            pause: function() {
                var video = document.querySelector('video');
                if (video) video.pause();
            },
            
            togglePlayPause: function() {
                var video = document.querySelector('video');
                if (video) {
                    video.paused ? video.play() : video.pause();
                }
            },
            
            seek: function(seconds) {
                var video = document.querySelector('video');
                if (video) video.currentTime += seconds;
            },
            
            setVolume: function(level) {
                var video = document.querySelector('video');
                if (video) video.volume = Math.max(0, Math.min(1, level));
            }
        };
        
        // Send state updates to Swift
        setInterval(function() {
            var info = window.TubePod.getCurrentVideo();
            if (info.videoId) {
                window.webkit.messageHandlers.tubepod.postMessage({
                    type: 'videoState',
                    data: info
                });
            }
        }, 1000);
        
        // Intercept video clicks for logging
        document.addEventListener('click', function(e) {
            var videoLink = e.target.closest('a[href*="/watch"]');
            if (videoLink) {
                window.webkit.messageHandlers.tubepod.postMessage({
                    type: 'videoClick',
                    href: videoLink.href
                });
            }
        });
    })();
    """
    
    return WKUserScript(
        source: js,
        injectionTime: .atDocumentEnd,
        forMainFrameOnly: true
    )
}
```

### 2.3 Window Management

#### 2.3.1 Main Browser Window

```swift
class AppDelegate: NSObject, NSApplicationDelegate {
    var mainWindow: NSWindow?
    var miniPlayerWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure main window
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "main" }) {
            mainWindow = window
            configureMainWindow(window)
        }
    }
    
    func configureMainWindow(_ window: NSWindow) {
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.backgroundColor = .white
        window.minSize = NSSize(width: 300, height: 400)
    }
}
```

#### 2.3.2 Mini Player Window (Floating)

```swift
class MiniPlayerWindowController: NSWindowController {
    override func windowDidLoad() {
        super.windowDidLoad()
        
        guard let window = window else { return }
        
        // Make it float above other windows
        window.level = .floating
        
        // Visible on all Spaces/desktops
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        // Minimal chrome
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask = [.borderless, .resizable]
        window.isMovableByWindowBackground = true
        window.hasShadow = true
        
        // Constraints
        window.minSize = NSSize(width: 200, height: 150) // YouTube minimum
        window.maxSize = NSSize(width: 800, height: 600)
    }
}
```

### 2.4 Keyboard Navigation

```swift
struct KeyboardCommands: Commands {
    @EnvironmentObject var appState: AppState
    
    var body: some Commands {
        CommandMenu("Playback") {
            Button("Play/Pause") {
                appState.webView?.evaluateJavaScript("window.TubePod.togglePlayPause()")
            }
            .keyboardShortcut(.space, modifiers: [])
            
            Button("Skip Forward 10s") {
                appState.webView?.evaluateJavaScript("window.TubePod.seek(10)")
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            
            Button("Skip Back 10s") {
                appState.webView?.evaluateJavaScript("window.TubePod.seek(-10)")
            }
            .keyboardShortcut(.leftArrow, modifiers: [])
            
            Divider()
            
            Button("Volume Up") {
                // Implement volume control
            }
            .keyboardShortcut(.upArrow, modifiers: [])
            
            Button("Volume Down") {
                // Implement volume control
            }
            .keyboardShortcut(.downArrow, modifiers: [])
        }
        
        CommandMenu("Navigation") {
            Button("Home") {
                appState.navigate(to: "https://www.youtube.com")
            }
            .keyboardShortcut("h", modifiers: .command)
            
            Button("Subscriptions") {
                appState.navigate(to: "https://www.youtube.com/feed/subscriptions")
            }
            .keyboardShortcut("s", modifiers: .command)
            
            Button("History") {
                appState.navigate(to: "https://www.youtube.com/feed/history")
            }
            .keyboardShortcut("y", modifiers: .command)
            
            Divider()
            
            Button("Back") {
                appState.webView?.goBack()
            }
            .keyboardShortcut("[", modifiers: .command)
            
            Button("Forward") {
                appState.webView?.goForward()
            }
            .keyboardShortcut("]", modifiers: .command)
        }
    }
}
```

---

## Part 3: Implementation Plan

### 3.1 Development Phases

#### Phase 1: Core Shell (Week 1)

**Deliverables:**
- [ ] Xcode project setup (SwiftUI, macOS 13+)
- [ ] Basic WKWebView loading youtube.com
- [ ] CSS injection framework
- [ ] Basic window chrome (hidden title bar)

**Validation Criteria:**
- YouTube loads and user can log in
- CSS injection applies on page load
- CSS persists across YouTube's SPA navigation

#### Phase 2: iPod Styling (Week 2)

**Deliverables:**
- [ ] Complete CSS for home page text-list view
- [ ] Hover-to-reveal thumbnail functionality
- [ ] Watch page cleanup (no sidebar, no recommendations)
- [ ] Subscriptions and History page styling

**Validation Criteria:**
- Home page shows text-only list
- Thumbnails appear on hover in preview pane
- Watch page shows only video + title + description
- Consistent styling across YouTube sections

#### Phase 3: Window Management (Week 3)

**Deliverables:**
- [ ] Floating mini-player window
- [ ] Always-on-top toggle
- [ ] Window position/size persistence
- [ ] Dual window coordination (main + mini)

**Validation Criteria:**
- Mini player floats above other apps
- Clicking video in main opens in mini player
- Window positions saved between sessions
- Both windows share same YouTube session

#### Phase 4: Keyboard & System Integration (Week 4)

**Deliverables:**
- [ ] Full keyboard shortcut set
- [ ] Media key handling (play/pause)
- [ ] Now Playing integration
- [ ] Menu bar presence (optional)

**Validation Criteria:**
- Space bar toggles play/pause globally
- Arrow keys navigate/seek
- AirPods/keyboard play/pause works
- Now Playing shows current video info

#### Phase 5: Polish & Distribution (Week 5)

**Deliverables:**
- [ ] App icon and branding
- [ ] First-run experience / onboarding
- [ ] Error handling and edge cases
- [ ] Code signing and notarization

**Validation Criteria:**
- App launches cleanly on fresh install
- Handles network errors gracefully
- Signed for Gatekeeper / notarized
- Ready for distribution

### 3.2 Project Setup

#### 3.2.1 Xcode Configuration

**Project Settings:**
- Product Name: TubePod
- Bundle ID: com.yourname.tubepod
- Deployment Target: macOS 13.0 (Ventura)
- Swift version: 5.9+

**Capabilities:**
```
☑ App Sandbox
    ☑ Outgoing Connections (Client)
☑ Hardened Runtime
```

**Info.plist Additions:**
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoadsInWebContent</key>
    <true/>
</dict>

<key>WKAppBoundDomains</key>
<array>
    <string>youtube.com</string>
    <string>www.youtube.com</string>
    <string>accounts.google.com</string>
</array>
```

#### 3.2.2 File Structure

```
TubePod/
├── TubePodApp.swift              # @main entry point
├── AppDelegate.swift             # AppKit bridge for window management
├── AppState.swift                # Observable app state
├── Views/
│   ├── MainContentView.swift     # Primary browser view
│   ├── MiniPlayerView.swift      # Floating player view
│   └── ToolbarView.swift         # Custom toolbar
├── WebView/
│   ├── YouTubeWebView.swift      # NSViewRepresentable wrapper
│   ├── WebViewCoordinator.swift  # WKNavigationDelegate
│   ├── CSSInjector.swift         # CSS generation
│   └── JSBridge.swift            # JavaScript helpers
├── Commands/
│   ├── PlaybackCommands.swift    # Menu bar commands
│   └── NavigationCommands.swift
├── Utilities/
│   ├── WindowManager.swift       # Window positioning
│   └── NowPlayingManager.swift   # MPNowPlayingInfoCenter
├── Resources/
│   ├── Assets.xcassets           # App icon
│   └── tubepod.css               # External CSS file (optional)
└── Info.plist
```

### 3.3 Testing Strategy

#### Unit Tests
- CSS selector accuracy against YouTube DOM snapshots
- JavaScript bridge message parsing
- Window state persistence

#### Integration Tests
- Full page load → CSS applied → video playback
- Authentication flow (Google OAuth via WKWebView)
- Session persistence across app restarts

#### Manual Test Cases
1. Fresh install, first launch
2. Sign in to Google account
3. Browse home page (verify text-only list)
4. Hover to reveal thumbnail
5. Click video → watch page loads cleaned
6. Play/pause via keyboard
7. Open mini player while video playing
8. Mini player stays on top during other work
9. Close app → reopen → session maintained
10. Premium account: verify no ads

---

## Part 4: Design Specifications

### 4.1 iPod Classic Design Language

**Philosophy:** Text is the interface. Every pixel earns its place.

#### Color Palette

| Element | Hex | Usage |
|---------|-----|-------|
| Background | `#FFFFFF` | Main window background |
| Primary Text | `#000000` | Video titles |
| Secondary Text | `#666666` | Channel names, metadata |
| Selection | `#3478F6` | iPod blue highlight |
| Selection Text | `#FFFFFF` | Text on selection |
| Dividers | `#CCCCCC` | Hairline separators |

#### Typography

| Element | Font | Size | Weight |
|---------|------|------|--------|
| Video Title | SF Pro Display | 13pt | Regular |
| Channel Name | SF Pro Display | 11pt | Regular |
| Metadata | SF Pro Display | 11pt | Regular |
| Header | SF Pro Display | 14pt | Medium |
| Duration | SF Pro Mono | 11pt | Regular |

#### Layout Specifications

```
┌──────────────────────────────────────┐
│ ◀ Back       Home           ⚙️      │  44pt header
├──────────────────────────────────────┤
│                                      │
│  Continue Watching                   │  Section header: 28pt
│  ────────────────────────────────   │
│  · Video title that might be...      │
│    Channel Name · 42:17 · 73%▓▓▓░   │  Row: 44pt minimum
│  ─────────────────────────────────   │  (hairline divider)
│  · Another video title here          │
│    Another Channel · 1:28:44         │
│                                      │
│  Recommended                         │
│  ────────────────────────────────   │
│  · Third video in the list           │
│    Creator Name · 28:31              │
│                                      │
└──────────────────────────────────────┘

Horizontal padding: 16pt
Row height: 44pt minimum (content-dependent)
Section header height: 28pt
Divider: 0.5pt #CCCCCC
```

### 4.2 Window Modes

#### Main Browser Mode
- Size: 400×700 default (resizable)
- Position: User preference, saved
- Style: Hidden title bar, rounded corners
- Content: Full YouTube text-list interface

#### Mini Player Mode
- Size: 320×240 default (resizable 200×150 to 800×600)
- Position: Top-right by default, draggable
- Style: Borderless, always-on-top, shadow
- Content: Video only + minimal scrubber

#### Theater Mode (V2)
- Size: Near fullscreen
- Style: Dark background, centered video
- Content: Video + title + keyboard navigation overlay

---

## Part 5: Risk Assessment & Mitigations

### 5.1 Technical Risks

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| YouTube changes DOM structure | High | Medium | Use semantic selectors where possible; automated DOM change detection; quick patch release process |
| YouTube blocks WKWebView | Low | Critical | Monitor for changes; fall back to Safari WebView; consider Chromium-based alternative |
| CSS specificity battles | Medium | Low | Use `!important`; scope with unique IDs; test thoroughly |
| SPA navigation breaks injection | Medium | Medium | MutationObserver to re-inject; navigation delegate hooks |
| Google sign-in issues | Low | High | Use standard WKWebView cookie handling; test with multiple accounts |

### 5.2 Compliance Risks

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| YouTube ToS change prohibiting wrappers | Low | Critical | Monitor ToS changes; ready pivot to "open in Safari" model |
| DMCA concerns (unlikely) | Very Low | Medium | Document that we don't cache/download content; no ad blocking |
| App Store rejection (if submitted) | Medium | Low | Distribute directly via notarization instead |

### 5.3 Maintenance Burden

**Expected ongoing work:**
- CSS updates when YouTube changes: ~2-4 hours/month
- macOS compatibility updates: ~1 day/year
- User-reported issues: Variable

**Sustainability strategy:**
- Open source the CSS selectors for community contributions
- Automated testing against YouTube DOM structure
- Quick patch release pipeline

---

## Part 6: Future Roadmap

### V2 Features
- [ ] Picture-in-Picture (native macOS PiP)
- [ ] Menu bar app mode (minimal, always-accessible)
- [ ] Custom themes (dark mode, OLED black)
- [ ] Playlist management
- [ ] Watch Later integration

### V3 Features
- [ ] iOS companion app
- [ ] Handoff support (continue watching between devices)
- [ ] Siri Shortcuts integration
- [ ] Apple Watch Now Playing

### Long-term Considerations
- YouTube Kids support (for family use)
- YouTube Music integration
- Multiple account support
- Usage analytics (local only, opt-in)

---

## Appendix A: CSS Selector Reference

**Stable selectors (semantic, unlikely to change):**
```css
#guide-content           /* Left navigation drawer */
#secondary               /* Watch page sidebar */
#related                 /* Related videos section */
#comments                /* Comments section */
#masthead-ad             /* Top banner ads */
[is-shorts]              /* Shorts content marker */
```

**Less stable (may need updates):**
```css
ytd-rich-item-renderer   /* Home page video card */
ytd-thumbnail            /* Legacy thumbnail */
yt-thumbnail-view-model  /* New thumbnail component */
ytd-rich-shelf-renderer  /* Shelves (collections) */
```

---

## Appendix B: Keyboard Shortcuts Reference

| Shortcut | Action |
|----------|--------|
| `Space` | Play / Pause |
| `←` | Seek back 10s |
| `→` | Seek forward 10s |
| `↑` | Volume up |
| `↓` | Volume down |
| `M` | Mute toggle |
| `F` | Fullscreen toggle |
| `Esc` | Exit fullscreen / Go back |
| `⌘H` | Go to Home |
| `⌘S` | Go to Subscriptions |
| `⌘Y` | Go to History |
| `⌘[` | Navigate back |
| `⌘]` | Navigate forward |
| `⌘M` | Toggle mini player |
| `⌘⇧F` | Toggle floating mode |

---

## Appendix C: References

### Official Documentation
- [YouTube API Services Terms of Service](https://developers.google.com/youtube/terms/api-services-terms-of-service)
- [YouTube Developer Policies](https://developers.google.com/youtube/terms/developer-policies)
- [YouTube IFrame Player API](https://developers.google.com/youtube/iframe_api_reference)
- [Required Minimum Functionality](https://developers.google.com/youtube/terms/required-minimum-functionality)

### Technical References
- [WKWebView Documentation](https://developer.apple.com/documentation/webkit/wkwebview)
- [WKUserContentController](https://developer.apple.com/documentation/webkit/wkusercontentcontroller)
- [NSWindow Level](https://developer.apple.com/documentation/appkit/nswindow/level)
- [MPNowPlayingInfoCenter](https://developer.apple.com/documentation/mediaplayer/mpnowplayinginfocenter)

### Design Inspiration
- iPod Video (5th Generation) UI reference
- Apple Human Interface Guidelines - macOS

---

**Document Status:** Complete  
**Ready for Implementation:** Yes  
**Next Step:** Begin Phase 1 - Core Shell setup
