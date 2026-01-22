# Internal Services Contract

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21

This document defines the internal service interfaces for TubePod.

## AuthService

Handles Google OAuth authentication for YouTube API access.

### Interface

```swift
protocol AuthServiceProtocol {
    var authState: AuthState { get }
    var isSignedIn: Bool { get }

    func signIn() async throws
    func signOut()
    func refreshTokenIfNeeded() async throws -> String
}
```

### Methods

#### signIn()
Initiates OAuth flow using ASWebAuthenticationSession.

**Preconditions**: User is not signed in
**Postconditions**: `authState.isSignedIn == true`, tokens stored in Keychain
**Errors**:
- `AuthError.userCancelled` - User dismissed sign-in
- `AuthError.networkError` - Network unavailable
- `AuthError.invalidResponse` - OAuth response malformed

#### signOut()
Clears authentication state and removes tokens.

**Preconditions**: None
**Postconditions**: `authState.isSignedIn == false`, Keychain cleared

#### refreshTokenIfNeeded()
Returns valid access token, refreshing if expired.

**Preconditions**: `authState.isSignedIn == true`
**Returns**: Valid access token string
**Errors**:
- `AuthError.notSignedIn` - No refresh token available
- `AuthError.refreshFailed` - Token refresh failed, user must re-auth

---

## NavigationService

Manages hierarchical menu navigation state.

### Interface

```swift
protocol NavigationServiceProtocol {
    var currentPath: [MenuNode] { get }
    var currentNode: MenuNode { get }
    var canGoBack: Bool { get }

    func push(_ node: MenuNode)
    func pop()
    func popToRoot()
    func navigate(to node: MenuNode)
}
```

### Methods

#### push(_ node: MenuNode)
Adds node to navigation stack with slide-left animation.

**Preconditions**: None
**Postconditions**: `currentPath.last == node`
**Animation**: 250ms slide-left

#### pop()
Removes top node from stack with slide-right animation.

**Preconditions**: `canGoBack == true`
**Postconditions**: Previous node becomes current
**Animation**: 250ms slide-right

#### popToRoot()
Clears stack, returns to home menu.

**Preconditions**: None
**Postconditions**: `currentPath.count == 1`, at home menu

---

## PersistenceService

Manages local video list and history persistence.

### Interface

```swift
protocol PersistenceServiceProtocol {
    var videos: [Video] { get }
    var localHistory: [HistoryEntry] { get }

    func addVideo(_ video: Video)
    func removeVideo(id: String)
    func addHistoryEntry(videoId: String, watchedDuration: TimeInterval)
    func clearHistory()
    func save() async throws
    func load() async throws
}
```

### Storage Location
`~/Library/Application Support/TubePod/videos.json`

### Constraints
- Maximum 200 videos (FIFO eviction)
- Maximum 100 history entries (FIFO eviction)
- Debounced save (1 second after last modification)

---

## KeychainService

Secure storage for OAuth tokens.

### Interface

```swift
protocol KeychainServiceProtocol {
    func store(accessToken: String, refreshToken: String, expiresAt: Date) throws
    func retrieveTokens() throws -> (accessToken: String, refreshToken: String, expiresAt: Date)
    func clearTokens() throws
}
```

### Keychain Items
- Service: `com.tubepod.app`
- Account: `youtube-oauth`
- Data: JSON encoded token structure

---

## PlaybackService

Manages video playback state and WebView communication.

### Interface

```swift
protocol PlaybackServiceProtocol {
    var state: PlaybackState { get }
    var currentVideo: Video? { get }
    var isPlaying: Bool { get }

    func play(video: Video)
    func pause()
    func resume()
    func seek(to time: TimeInterval)
    func seekRelative(by seconds: TimeInterval)
}
```

### State Updates
- Playback state published via `@Published` property
- Progress updates at 1Hz minimum during playback
- State persists across navigation (video continues playing)

---

## YouTubeAPIService (Extended)

Extended interface for authenticated YouTube API access.

### Interface

```swift
protocol YouTubeAPIServiceProtocol {
    // Existing (no auth required)
    func fetchVideo(videoId: String) async throws -> Video
    func searchVideos(query: String) async throws -> [Video]
    func fetchTrendingVideos() async throws -> [Video]

    // NEW: Requires authentication
    func fetchSubscriptions() async throws -> [Channel]
    func fetchChannelVideos(channelId: String) async throws -> [Video]
    func fetchPlaylists() async throws -> [Playlist]
    func fetchPlaylistVideos(playlistId: String) async throws -> [Video]
    func fetchLikedVideos() async throws -> [Video]
    func fetchWatchLater() async throws -> [Video]
}
```

### Error Handling

```swift
enum YouTubeAPIError: Error {
    case notAuthenticated
    case quotaExceeded
    case networkError(underlying: Error)
    case invalidResponse
    case videoUnavailable
    case channelNotFound
}
```

### Caching Strategy
- Cache responses in memory for 5 minutes
- Invalidate cache on explicit refresh
- Return cached data immediately, refresh in background

---

## Event Flow Diagrams

### Sign In Flow
```
User taps "Sign In"
    → AuthService.signIn()
    → ASWebAuthenticationSession opens browser
    → User completes Google sign-in
    → Redirect captured, auth code extracted
    → Exchange code for tokens
    → KeychainService.store(tokens)
    → AuthState updated (isSignedIn = true)
    → NavigationService refreshes current view
    → YouTubeAPIService.fetchSubscriptions()
```

### Video Selection Flow
```
User navigates to video in list
    → User presses Enter or clicks
    → PlaybackService.play(video)
    → VideoPlayerView loads YouTube embed
    → PlaybackState updated (isPlaying = true)
    → NowPlayingBar appears/updates
    → PersistenceService.addHistoryEntry()
```

### Navigation Flow
```
User at Home menu
    → Selects "Subscriptions" (has chevron)
    → NavigationService.push(.subscriptions)
    → View animates slide-left (250ms)
    → YouTubeAPIService.fetchSubscriptions()
    → Channel list displayed
    → User selects channel
    → NavigationService.push(.channel(channel))
    → View animates slide-left (250ms)
    → YouTubeAPIService.fetchChannelVideos(channelId)
    → Video list displayed
```
