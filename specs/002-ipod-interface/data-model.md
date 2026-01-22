# Data Model: TubePod iPod-Inspired Interface

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21

## Entity Relationship Diagram

```
┌─────────────────┐       ┌─────────────────┐
│   AuthState     │       │     Video       │
├─────────────────┤       ├─────────────────┤
│ isSignedIn      │       │ id: String      │
│ accessToken     │       │ title           │
│ refreshToken    │       │ channelName     │
│ expiresAt       │       │ channelId       │
│ userEmail       │       │ duration        │
│ userName        │       │ viewCount       │
└─────────────────┘       │ publishedAt     │
                          │ thumbnailURL    │
                          │ isUnavailable   │
                          └────────┬────────┘
                                   │
                                   │ 1:N
                                   ▼
┌─────────────────┐       ┌─────────────────┐
│    Channel      │◄──────│   Playlist      │
├─────────────────┤  1:N  ├─────────────────┤
│ id: String      │       │ id: String      │
│ name            │       │ title           │
│ thumbnailURL    │       │ itemCount       │
│ subscriberCount │       │ thumbnailURL    │
│ videoCount      │       │ isSystemPlaylist│
└─────────────────┘       └─────────────────┘
        │                         │
        │ 1:N                     │ N:M
        ▼                         ▼
┌─────────────────┐       ┌─────────────────┐
│   Subscription  │       │  PlaylistItem   │
├─────────────────┤       ├─────────────────┤
│ channelId       │       │ playlistId      │
│ subscribedAt    │       │ videoId         │
└─────────────────┘       │ position        │
                          └─────────────────┘

┌─────────────────┐       ┌─────────────────┐
│   MenuNode      │       │  PlaybackState  │
├─────────────────┤       ├─────────────────┤
│ type: MenuType  │       │ currentVideo    │
│ title: String   │       │ isPlaying       │
│ items: [Any]    │       │ currentTime     │
│ parent: MenuNode│       │ duration        │
└─────────────────┘       │ volume          │
                          └─────────────────┘

┌─────────────────┐
│  NavigationPath │
├─────────────────┤
│ stack: [MenuNode]│
│ currentIndex    │
└─────────────────┘
```

## Entity Definitions

### Video

Represents a YouTube video.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | String | Yes | YouTube video ID (11 chars) |
| title | String | Yes | Video title |
| channelName | String | Yes | Channel display name |
| channelId | String? | No | YouTube channel ID |
| duration | TimeInterval? | No | Duration in seconds |
| viewCount | Int? | No | View count |
| publishedAt | Date? | No | Publication date |
| thumbnailURL | URL? | No | Thumbnail image URL |
| isUnavailable | Bool | No | True if video is deleted/private/blocked |

**Validation Rules**:
- `id` must be exactly 11 characters (alphanumeric + `-` + `_`)
- `title` must not be empty
- `channelName` must not be empty
- `duration` must be >= 0 if present

**State Transitions**: None (immutable entity)

---

### Channel

Represents a YouTube channel.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | String | Yes | YouTube channel ID |
| name | String | Yes | Channel display name |
| thumbnailURL | URL? | No | Channel avatar URL |
| subscriberCount | Int? | No | Subscriber count |
| videoCount | Int? | No | Total video count |

**Validation Rules**:
- `id` must start with "UC" and be 24 characters
- `name` must not be empty

---

### Playlist

Represents a YouTube playlist (user-created or system).

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | String | Yes | YouTube playlist ID |
| title | String | Yes | Playlist title |
| itemCount | Int | Yes | Number of videos |
| thumbnailURL | URL? | No | Playlist thumbnail |
| isSystemPlaylist | Bool | Yes | True for Watch Later, Liked Videos |

**System Playlists**:
- `WL` - Watch Later
- `LL` - Liked Videos
- `HL` - History (local only)

---

### AuthState

Represents the user's authentication state.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| isSignedIn | Bool | Yes | Authentication status |
| accessToken | String? | No | OAuth access token |
| refreshToken | String? | No | OAuth refresh token |
| expiresAt | Date? | No | Token expiry time |
| userEmail | String? | No | User's email |
| userName | String? | No | User's display name |

**State Transitions**:
```
SignedOut → SigningIn → SignedIn → RefreshingToken → SignedIn
                    ↓                           ↓
               SignInFailed              TokenExpired → SignedOut
```

**Validation Rules**:
- When `isSignedIn` is true, `accessToken` must not be nil
- `expiresAt` should be checked before API calls

---

### MenuNode

Represents a node in the hierarchical navigation.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| type | MenuType | Yes | Type of menu content |
| title | String | Yes | Display title |
| subtitle | String? | No | Optional subtitle |
| hasChevron | Bool | Yes | Shows > indicator |

**MenuType Enum**:
```swift
enum MenuType {
    case home
    case subscriptions
    case library
    case trending
    case search
    case channel(Channel)
    case playlist(Playlist)
    case videoList([Video])
    case video(Video)  // Leaf node - plays video
}
```

---

### PlaybackState

Represents the current playback state.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| currentVideo | Video? | No | Currently playing video |
| isPlaying | Bool | Yes | Play/pause state |
| currentTime | TimeInterval | Yes | Current position |
| duration | TimeInterval | Yes | Video duration |
| volume | Double | Yes | Volume level (0.0-1.0) |

**State Transitions**:
```
Idle → Loading → Playing ⇄ Paused → Ended → Idle
              ↓
           Failed → Idle
```

---

### NavigationPath

Represents the navigation stack.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| stack | [MenuNode] | Yes | Navigation history |
| selectedIndex | Int | Yes | Currently selected item index |

**Operations**:
- `push(node)`: Add to stack
- `pop()`: Remove last, return to previous
- `popToRoot()`: Clear stack, go to home
- `current`: Current top of stack

---

### PersistedVideoList

Represents the locally saved video collection.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| version | Int | Yes | Schema version for migrations |
| videos | [Video] | Yes | Persisted videos |
| localHistory | [HistoryEntry] | Yes | Local watch history |
| lastUpdated | Date | Yes | Last modification time |

**HistoryEntry**:
| Field | Type | Required | Description |
|-------|------|----------|-------------|
| videoId | String | Yes | Reference to Video |
| watchedAt | Date | Yes | When video was watched |
| watchedDuration | TimeInterval | Yes | How long watched |

**Constraints**:
- Maximum 200 videos
- Maximum 100 history entries
- FIFO eviction when limit reached

---

## Indexes and Lookups

| Entity | Index | Purpose |
|--------|-------|---------|
| Video | by id | Quick lookup for persistence |
| Channel | by id | Subscription lookup |
| Playlist | by id | Playlist navigation |
| HistoryEntry | by watchedAt DESC | Recent history display |

## Schema Version

**Current Version**: 1

**Migration Strategy**:
- Store version number in persisted JSON
- On load, check version and migrate if needed
- Preserve user data during migrations
