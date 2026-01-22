# Research: TubePod iPod-Inspired Interface

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21

## Research Topics

### 1. Google OAuth for YouTube Data API v3

**Decision**: Use ASWebAuthenticationSession for macOS OAuth flow with Google's authorization endpoints.

**Rationale**:
- ASWebAuthenticationSession is Apple's recommended approach for OAuth on macOS
- Handles the browser redirect flow securely within the app sandbox
- Supports PKCE (Proof Key for Code Exchange) for enhanced security
- No third-party dependencies required

**Implementation Details**:
- Authorization endpoint: `https://accounts.google.com/o/oauth2/v2/auth`
- Token endpoint: `https://oauth2.googleapis.com/token`
- Required scopes:
  - `https://www.googleapis.com/auth/youtube.readonly` (subscriptions, playlists, liked videos)
  - `https://www.googleapis.com/auth/youtube` (if writing watch history)
- Store tokens in Keychain using Security framework
- Refresh tokens before expiry (tokens last 1 hour)

**Alternatives Considered**:
- GoogleSignIn SDK: Adds dependency, overkill for simple OAuth
- WKWebView manual flow: Less secure, harder to maintain
- AppAuth library: Good but adds external dependency

---

### 2. YouTube Data API v3 Endpoints for User Content

**Decision**: Use standard YouTube Data API v3 endpoints for all user content access.

**Rationale**:
- Official API with well-documented responses
- Supports all required features (subscriptions, library, search)
- 10,000 units/day quota is sufficient for personal use
- ToS compliant by design

**Endpoints Required**:

| Feature | Endpoint | Quota Cost |
|---------|----------|------------|
| Subscriptions | `GET /subscriptions?mine=true` | 1 unit |
| Channel videos | `GET /search?channelId={id}&order=date` | 100 units |
| Watch history | Not available via API (privacy) | N/A |
| Liked videos | `GET /videos?myRating=like` | 1 unit |
| Playlists | `GET /playlists?mine=true` | 1 unit |
| Playlist items | `GET /playlistItems?playlistId={id}` | 1 unit |
| Search | `GET /search?q={query}` | 100 units |
| Trending | `GET /videos?chart=mostPopular` | 1 unit |

**Watch History Limitation**: YouTube Data API v3 does not expose watch history. Options:
1. Skip watch history feature (recommended for MVP)
2. Use YouTube website scraping (violates ToS - rejected)
3. Track history locally within TubePod only

**Decision**: Implement local-only watch history tracking within TubePod. User's YouTube-wide history won't be accessible.

---

### 3. Hierarchical Menu Navigation Pattern

**Decision**: Implement a stack-based navigation model with SwiftUI NavigationStack equivalent.

**Rationale**:
- Maps directly to iPod's push/pop navigation model
- SwiftUI's NavigationStack (macOS 13+) provides built-in animation support
- Easy to implement breadcrumb/back functionality
- State restoration is straightforward with codable navigation path

**Implementation Pattern**:
```
MenuNode (enum):
├── home(items: [MenuNode])
├── subscriptions(channels: [Channel])
├── library(items: [LibrarySection])
├── trending(videos: [Video])
├── search(query: String?, results: [Video])
├── channel(channel: Channel, videos: [Video])
├── playlist(playlist: Playlist, videos: [Video])
└── videoList(title: String, videos: [Video])
```

**Navigation Stack**:
- Use `@State private var path: [MenuNode] = []`
- Push: `path.append(node)`
- Pop: `path.removeLast()`
- Home: `path.removeAll()`

**Animation**:
- Use `.navigationTransition(.slide)` for horizontal slide
- Duration: 250ms to match iPod feel

**Alternatives Considered**:
- Custom UIKit-style navigation: More control but more code
- Sheet-based navigation: Doesn't match iPod mental model
- TabView: Not hierarchical, doesn't match iPod

---

### 4. Keyboard Navigation in SwiftUI Lists

**Decision**: Use `.focusable()` modifier with custom key handlers for iPod-style navigation.

**Rationale**:
- SwiftUI's focus system works well on macOS 13+
- `.onKeyPress` modifier allows intercepting arrow keys
- Can implement wrap-around and continuous scroll behavior
- Integrates with VoiceOver accessibility

**Implementation Pattern**:
```swift
ForEach(items.indices, id: \.self) { index in
    ItemRow(item: items[index])
        .focusable()
        .focused($focusedIndex, equals: index)
}
.onKeyPress(.downArrow) {
    focusedIndex = min(focusedIndex + 1, items.count - 1)
    return .handled
}
.onKeyPress(.upArrow) {
    focusedIndex = max(focusedIndex - 1, 0)
    return .handled
}
.onKeyPress(.return) {
    selectItem(at: focusedIndex)
    return .handled
}
```

**Keyboard Shortcuts (App-wide)**:
| Key | Action |
|-----|--------|
| ↑/↓ | Navigate list |
| ←/→ | Seek video (when playing) |
| Return | Select/play |
| Escape | Go back |
| Space | Play/pause |
| Cmd+H | Go to Home |
| Cmd+F | Focus search |
| Cmd+V | Paste URL |

---

### 5. Video List Persistence

**Decision**: Use JSON file storage with Codable for video list persistence.

**Rationale**:
- Simple and lightweight for 200 videos (~100KB max)
- No database dependencies
- Easy to debug and backup
- Codable provides type-safe serialization

**Storage Location**:
- `~/Library/Application Support/TubePod/videos.json`
- Use FileManager to create directory if needed
- App Sandbox compatible

**Data Structure**:
```swift
struct PersistedVideoList: Codable {
    let version: Int  // For migration
    let videos: [Video]
    let lastUpdated: Date
}
```

**Sync Strategy**:
- Load on app launch
- Save after each modification (debounced 1s)
- Limit to 200 videos (FIFO for overflow)

**Alternatives Considered**:
- CoreData: Overkill for simple list storage
- SQLite: Adds complexity without benefit
- UserDefaults: Not suitable for larger data sets
- SwiftData: macOS 14+ only, too new

---

### 6. Now Playing Bar Implementation

**Decision**: Use overlay view at bottom of navigation container with shared playback state.

**Rationale**:
- Matches iPod's persistent "Now Playing" accessibility
- SwiftUI overlay is straightforward
- Shared ObservableObject for playback state
- Click-to-expand pattern is native macOS

**Implementation Pattern**:
```swift
struct RootView: View {
    @StateObject var playbackState = PlaybackState()

    var body: some View {
        ZStack(alignment: .bottom) {
            NavigationView(...)

            if playbackState.currentVideo != nil {
                NowPlayingBar()
                    .environmentObject(playbackState)
            }
        }
    }
}
```

**Now Playing Bar Contents**:
- Video title (truncated)
- Channel name
- Progress bar (thin, minimal)
- Elapsed / remaining time
- Tap to expand to full player

---

## Resolved Unknowns Summary

| Topic | Resolution |
|-------|------------|
| OAuth approach | ASWebAuthenticationSession with PKCE |
| Watch history | Local-only tracking (API doesn't expose) |
| Navigation pattern | Stack-based with MenuNode enum |
| Keyboard handling | .focusable() + .onKeyPress modifiers |
| Video persistence | JSON file in Application Support |
| Now Playing | Overlay with shared ObservableObject |

## Open Questions for Implementation

1. **Quota management**: Should we show quota usage to users? (Recommendation: No, just handle 403 gracefully)
2. **Offline mode**: Cache video metadata locally? (Recommendation: Yes, show cached data with "offline" indicator)
3. **Token refresh UI**: Show spinner during refresh or refresh proactively? (Recommendation: Proactive refresh 5 min before expiry)
