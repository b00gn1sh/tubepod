# Implementation Plan: TubePod iPod-Inspired Interface

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/002-ipod-interface/spec.md`

## Summary

Build an iPod-style interface for TubePod that provides full YouTube integration (OAuth authentication, subscriptions, library, search) through a text-first, hierarchical menu system. The interface uses SwiftUI for native macOS rendering with WKWebView for YouTube embed playback. Core features include keyboard-first navigation, the signature blue selection bar (#3478F6), and smooth 250ms slide animations for menu transitions.

## Technical Context

**Language/Version**: Swift 5.9+
**Primary Dependencies**: SwiftUI, WebKit (WKWebView), AppKit (NSWindow), AuthenticationServices (ASWebAuthenticationSession for OAuth)
**Storage**: UserDefaults for preferences, Keychain for OAuth tokens, local JSON for video list persistence (up to 200 videos)
**Testing**: XCTest for unit tests, XCUITest for UI automation
**Target Platform**: macOS 13.0 (Ventura) or later
**Project Type**: Native macOS app with SPM package for features
**Performance Goals**: 60fps scrolling, 50ms keyboard navigation response, 250ms menu transitions, 3s launch time
**Constraints**: YouTube ToS compliance (embed playback with visible controls), App Sandbox with outgoing network only
**Scale/Scope**: Single-user app, up to 200 persisted videos, 5 main menu items (Home, Subscriptions, Library, Trending, Search)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. YouTube ToS Compliance | ✅ PASS | Using official YouTube embed (youtube-nocookie.com), OAuth for auth, controls visible |
| II. Text-First Interface | ✅ PASS | Text-only lists by default, blue highlight bar, thumbnails hidden |
| III. Native macOS Experience | ✅ PASS | SwiftUI + AppKit, keyboard shortcuts for all actions, system integration |
| IV. Simplicity Over Features | ✅ PASS | 5 main menu items, hierarchical navigation, no unnecessary features |
| V. Graceful Degradation | ✅ PASS | oEmbed fallback for metadata, error states in UI, network failure handling |

**Technical Constraints Check:**
- Platform: macOS 13.0+ ✅
- Language: Swift 5.9+ with SwiftUI ✅
- WebView: WKWebView for YouTube embed ✅
- Storage: UserDefaults + Keychain ✅
- Distribution: Direct (notarized DMG) ✅
- No forbidden dependencies ✅

**Gate Status: PASSED** - Proceed to Phase 0

### Post-Phase 1 Re-check

| Principle | Status | Notes |
|-----------|--------|-------|
| I. YouTube ToS Compliance | ✅ PASS | OAuth via official Google endpoints, embed playback, no downloading |
| II. Text-First Interface | ✅ PASS | MenuNode/VideoListView are text-only, thumbnails hidden by default |
| III. Native macOS Experience | ✅ PASS | ASWebAuthenticationSession, Keychain, SwiftUI navigation |
| IV. Simplicity Over Features | ✅ PASS | 5 menu items, stack navigation, minimal service interfaces |
| V. Graceful Degradation | ✅ PASS | oEmbed fallback, local history when API unavailable, error enums defined |

**Post-Design Gate Status: PASSED**

## Project Structure

### Documentation (this feature)

```text
specs/002-ipod-interface/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (YouTube API contract definitions)
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
TubePod/
└── TubePodApp.swift                    # App entry point

TubePodPackage/
└── Sources/TubePodFeature/
    ├── Models/
    │   ├── AppState.swift              # Global app state
    │   ├── Video.swift                 # Video entity (extend from YouTubeAPIService)
    │   ├── Channel.swift               # NEW: Channel entity
    │   ├── Playlist.swift              # NEW: Playlist entity
    │   ├── MenuNode.swift              # NEW: Hierarchical menu model
    │   └── AuthState.swift             # NEW: OAuth authentication state
    ├── Services/
    │   ├── YouTubeAPIService.swift     # Existing: extend with OAuth, subscriptions, library
    │   ├── AuthService.swift           # NEW: Google OAuth handling
    │   ├── NavigationService.swift     # NEW: Menu stack management
    │   ├── PersistenceService.swift    # NEW: Video list persistence
    │   └── KeychainService.swift       # NEW: Secure token storage
    ├── Views/
    │   ├── MainContentView.swift       # REFACTOR: Replace with navigation-based layout
    │   ├── MenuView.swift              # NEW: iPod-style menu list
    │   ├── VideoListView.swift         # Existing: enhance with keyboard nav
    │   ├── VideoPlayerView.swift       # Existing: add overlay controls
    │   ├── ChannelListView.swift       # NEW: Subscriptions channel list
    │   ├── NowPlayingBar.swift         # NEW: Persistent playback bar
    │   ├── SignInView.swift            # NEW: OAuth sign-in prompt
    │   └── SearchView.swift            # NEW: Search input and results
    └── WebView/
        └── YouTubeWebView.swift        # Existing: YouTube embed wrapper

TubePodPackage/
└── Tests/TubePodFeatureTests/
    ├── NavigationTests.swift           # NEW: Menu navigation tests
    ├── KeyboardNavigationTests.swift   # NEW: Keyboard shortcut tests
    └── YouTubeAPIServiceTests.swift    # NEW: API service tests
```

**Structure Decision**: Native macOS app with SPM package. All new code goes in TubePodPackage/Sources/TubePodFeature/ following existing conventions. Tests in TubePodPackage/Tests/.

## Complexity Tracking

> No violations to justify - all choices align with Constitution principles.
