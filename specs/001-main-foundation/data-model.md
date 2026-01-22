# Data Model: TubePod Main Foundation

**Date**: 2026-01-21
**Source**: [spec.md](./spec.md) Key Entities section

## Overview

TubePod is a thin wrapper around youtube.com—it does not store video data locally. The data model focuses on application state management, not data persistence.

## Entities

### 1. AppState

**Purpose**: Central observable state for the application, shared across views.

| Field | Type | Description | Validation |
|-------|------|-------------|------------|
| `currentURL` | `URL?` | Currently loaded YouTube URL | Must be youtube.com domain |
| `isPlaying` | `Bool` | Whether video is currently playing | — |
| `currentVideoInfo` | `VideoInfo?` | Metadata for current video (if watching) | — |
| `appearanceMode` | `AppearanceMode` | User's light/dark preference | Enum: `.light`, `.dark` |
| `mainWindowConfig` | `WindowConfig` | Main window state | — |
| `miniPlayerConfig` | `WindowConfig?` | Mini-player state (nil if closed) | — |

**Lifecycle**: Created at app launch, persisted via `PreferencesManager`.

---

### 2. VideoInfo

**Purpose**: Represents metadata for the currently playing video, extracted via JS bridge.

| Field | Type | Description | Validation |
|-------|------|-------------|------------|
| `videoId` | `String` | YouTube video ID (from URL) | 11-character alphanumeric |
| `title` | `String?` | Video title | — |
| `channelName` | `String?` | Channel name | — |
| `currentTime` | `TimeInterval` | Current playback position (seconds) | >= 0 |
| `duration` | `TimeInterval` | Total video duration (seconds) | > 0 |
| `isPaused` | `Bool` | Whether playback is paused | — |

**Lifecycle**: Created when watch page loads, updated every 1 second via JS polling, cleared on navigation away.

**State Transitions**:
```
(none) → VideoInfo    [Navigate to watch page]
VideoInfo → VideoInfo [Playback state update]
VideoInfo → (none)    [Navigate away from watch page]
```

---

### 3. WindowConfig

**Purpose**: Persisted window position and size for restoration between sessions.

| Field | Type | Description | Validation |
|-------|------|-------------|------------|
| `frame` | `NSRect` | Window position and size | Within screen bounds |
| `isFloating` | `Bool` | Whether window is always-on-top | Mini-player only |
| `isVisible` | `Bool` | Whether window is currently shown | — |

**Persistence**: Stored in UserDefaults as encoded data.

**Validation Rules**:
- Mini-player: `frame.width >= 200`, `frame.height >= 150` (YouTube minimum)
- Main window: `frame.width >= 300`, `frame.height >= 400`
- Frame must be at least partially visible on a connected display

---

### 4. AppearanceMode (Enum)

**Purpose**: User preference for light or dark appearance.

| Case | Description |
|------|-------------|
| `.light` | iPod-style white background |
| `.dark` | Dark theme for low-light use |

**Default**: `.light` (per constitution principle II)

**Persistence**: Stored in UserDefaults as raw value string.

---

## Relationships

```
┌─────────────────────────────────────────────────┐
│                   AppState                       │
│  (ObservableObject, singleton)                   │
├─────────────────────────────────────────────────┤
│                                                  │
│  ┌──────────────┐    ┌──────────────────────┐   │
│  │ VideoInfo?   │    │ WindowConfig (main)  │   │
│  │ - videoId    │    │ - frame              │   │
│  │ - title      │    │ - isFloating=false   │   │
│  │ - currentTime│    │ - isVisible          │   │
│  │ - duration   │    └──────────────────────┘   │
│  │ - isPaused   │                               │
│  └──────────────┘    ┌──────────────────────┐   │
│                      │ WindowConfig? (mini) │   │
│  ┌──────────────┐    │ - frame              │   │
│  │AppearanceMode│    │ - isFloating=true    │   │
│  │ .light/.dark │    │ - isVisible          │   │
│  └──────────────┘    └──────────────────────┘   │
│                                                  │
└─────────────────────────────────────────────────┘
```

## Data Flow

### Video State Updates

```
YouTube Page → JS Bridge → WebViewCoordinator → AppState → Views
     │              │              │                │
     │   (1s poll)  │   (decode)   │   (publish)    │  (SwiftUI)
     └──────────────┴──────────────┴────────────────┴──────────
```

### Preference Changes

```
PreferencesView → AppState.appearanceMode → CSSInjector → WKWebView
                                          ↓
                        PreferencesManager → UserDefaults
```

### Window State Persistence

```
NSWindow.didMove/didResize → WindowManager → AppState → PreferencesManager → UserDefaults
                                                                    ↓
App Launch ← PreferencesManager.load() ← UserDefaults ←────────────┘
```

## Storage Summary

| Data | Storage Location | Persistence |
|------|------------------|-------------|
| Window positions | UserDefaults | App launches |
| Appearance mode | UserDefaults | App launches |
| YouTube session | WKWebsiteDataStore | 30+ days |
| Video info | In-memory only | Never persisted |

## Notes

- **No local video storage**: All video data stays on YouTube's servers
- **No API data caching**: Video metadata is extracted live, not stored
- **Session managed by YouTube**: We don't store auth tokens, WKWebView handles it
- **Minimal persistence**: Only window state and appearance preference are persisted
