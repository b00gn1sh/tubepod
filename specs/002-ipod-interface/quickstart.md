# Quickstart: TubePod iPod-Inspired Interface

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21

## Prerequisites

- macOS 13.0 (Ventura) or later
- Xcode 15.0+
- Swift 5.9+
- Google Cloud Console project with YouTube Data API v3 enabled
- OAuth 2.0 credentials (iOS/macOS app type)

## Setup

### 1. Clone and Checkout Branch

```bash
git checkout 002-ipod-interface
```

### 2. Configure Google OAuth Credentials

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create or select a project
3. Enable "YouTube Data API v3"
4. Create OAuth 2.0 credentials:
   - Application type: iOS
   - Bundle ID: `com.tubepod.app`
5. Download `client_secret.json`

### 3. Add Credentials to Project

Create `Config/Secrets.swift` (git-ignored):

```swift
enum Secrets {
    static let googleClientID = "YOUR_CLIENT_ID.apps.googleusercontent.com"
    // Note: iOS/macOS OAuth doesn't require client secret for PKCE flow
}
```

### 4. Build and Run

```bash
# Open workspace
open TubePod.xcworkspace

# Or build from command line
xcodebuild -workspace TubePod.xcworkspace -scheme TubePod -configuration Debug build
```

## Project Structure

```
TubePod/
├── TubePodApp.swift           # App entry point

TubePodPackage/Sources/TubePodFeature/
├── Models/
│   ├── Video.swift            # Video entity
│   ├── Channel.swift          # Channel entity (NEW)
│   ├── Playlist.swift         # Playlist entity (NEW)
│   ├── MenuNode.swift         # Navigation node (NEW)
│   └── AuthState.swift        # Auth state (NEW)
├── Services/
│   ├── YouTubeAPIService.swift # YouTube API (extend)
│   ├── AuthService.swift       # OAuth handling (NEW)
│   ├── NavigationService.swift # Menu navigation (NEW)
│   └── PersistenceService.swift# Local storage (NEW)
├── Views/
│   ├── MenuView.swift          # iPod-style menu (NEW)
│   ├── VideoListView.swift     # Video list (enhance)
│   ├── VideoPlayerView.swift   # YouTube embed (existing)
│   ├── NowPlayingBar.swift     # Playback bar (NEW)
│   └── SignInView.swift        # OAuth prompt (NEW)
└── WebView/
    └── YouTubeWebView.swift    # Embed wrapper (existing)
```

## Development Workflow

### Running Tests

```bash
# Unit tests
xcodebuild test -workspace TubePod.xcworkspace -scheme TubePodPackage -destination 'platform=macOS'

# UI tests
xcodebuild test -workspace TubePod.xcworkspace -scheme TubePodUITests -destination 'platform=macOS'
```

### Key Files to Modify

| Task | Primary File | Related Files |
|------|--------------|---------------|
| Add menu item | `MenuNode.swift` | `MenuView.swift` |
| New API endpoint | `YouTubeAPIService.swift` | `contracts/youtube-api.md` |
| Keyboard shortcut | `MainContentView.swift` | - |
| UI styling | View files | `ipod-classic-design.md` skill |

## Design Reference

### Colors (iPod Classic)
```swift
extension Color {
    static let iPodBlue = Color(hex: "3478F6")      // Selection highlight
    static let iPodBackground = Color.white         // List background
    static let iPodText = Color.black               // Primary text
    static let iPodSecondary = Color(hex: "666666") // Secondary text
    static let iPodDivider = Color(hex: "CCCCCC")   // Hairline dividers
}
```

### Typography
```swift
// List item title
.font(.system(size: 13))

// List item subtitle
.font(.system(size: 11))
.foregroundColor(.iPodSecondary)

// Header/menu title
.font(.system(size: 14, weight: .medium))
```

### Spacing
```swift
// Row height
.frame(height: 44)

// Horizontal padding
.padding(.horizontal, 16)

// Vertical padding between text
.padding(.vertical, 8)
```

## Testing Checklist

Before marking a task complete:

- [ ] Keyboard navigation works (↑↓ arrows, Enter, Escape)
- [ ] Selection highlight is full-width blue bar
- [ ] Animations are 250ms slide transitions
- [ ] Text-only display (no thumbnails by default)
- [ ] Error states show user-friendly messages
- [ ] Works at 400×500 minimum window size
- [ ] Works at 1200×900 maximum window size

## Common Issues

### OAuth redirect not captured
- Ensure URL scheme `com.tubepod.app` is registered in Info.plist
- Check ASWebAuthenticationSession is using correct callback URL

### API quota exceeded
- Wait until midnight Pacific Time for reset
- Check quota usage in Google Cloud Console
- Implement caching to reduce API calls

### Video embed not loading
- Verify WKWebView allows youtube-nocookie.com
- Check App Transport Security settings
- Ensure `mediaTypesRequiringUserActionForPlayback` is empty

## Related Documentation

- [Specification](spec.md)
- [Implementation Plan](plan.md)
- [Research](research.md)
- [Data Model](data-model.md)
- [YouTube API Contract](contracts/youtube-api.md)
- [Internal Services](contracts/internal-services.md)
