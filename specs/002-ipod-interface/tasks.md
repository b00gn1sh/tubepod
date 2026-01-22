# Tasks: TubePod iPod-Inspired Interface

**Branch**: `002-ipod-interface` | **Generated**: 2026-01-21
**Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

## User Story Summary

| Story | Priority | Description | Dependencies |
|-------|----------|-------------|--------------|
| US1 | P1 | Browse and Select Videos | Foundation |
| US2 | P1 | Watch Video with Minimal Controls | US1 |
| US3 | P1 | YouTube Account Integration | Foundation |
| US5 | P1 | Hierarchical Menu Navigation | Foundation |
| US6 | P2 | Keyboard-First Operation | US1, US5 |
| US8 | P2 | Search Videos | US3 |
| US4 | P3 | Add Videos via URL Paste | US1, US2 |
| US7 | P3 | Now Playing Bar | US2 |

---

## Phase 1: Setup

**Goal**: Initialize project structure and foundational models.

- [ ] T001 Create Config/Secrets.swift with Google OAuth client ID placeholder (git-ignored) in Config/Secrets.swift
- [ ] T002 [P] Create Video model with full field set (id, title, channelName, channelId, duration, viewCount, publishedAt, thumbnailURL, isUnavailable) in TubePodPackage/Sources/TubePodFeature/Models/Video.swift
- [ ] T003 [P] Create Channel model with fields (id, name, thumbnailURL, subscriberCount, videoCount) in TubePodPackage/Sources/TubePodFeature/Models/Channel.swift
- [ ] T004 [P] Create Playlist model with fields (id, title, itemCount, thumbnailURL, isSystemPlaylist) in TubePodPackage/Sources/TubePodFeature/Models/Playlist.swift
- [ ] T005 [P] Create AuthState model with fields (isSignedIn, accessToken, refreshToken, expiresAt, userEmail, userName) in TubePodPackage/Sources/TubePodFeature/Models/AuthState.swift
- [ ] T006 [P] Create MenuNode model with MenuType enum (home, subscriptions, library, trending, search, channel, playlist, videoList, video) in TubePodPackage/Sources/TubePodFeature/Models/MenuNode.swift
- [ ] T007 [P] Create PlaybackState model with fields (currentVideo, isPlaying, currentTime, duration, volume) in TubePodPackage/Sources/TubePodFeature/Models/PlaybackState.swift
- [ ] T008 [P] Create PersistedVideoList model with HistoryEntry for local persistence in TubePodPackage/Sources/TubePodFeature/Models/PersistedVideoList.swift
- [ ] T009 Add iPod color constants (iPodBlue #3478F6, background white, text black, secondary #666666, divider #CCCCCC) in TubePodPackage/Sources/TubePodFeature/Theme/Colors.swift

---

## Phase 2: Foundation

**Goal**: Core services that all user stories depend on.

- [ ] T010 Create KeychainService protocol and implementation for secure token storage in TubePodPackage/Sources/TubePodFeature/Services/KeychainService.swift
- [ ] T011 Create PersistenceService protocol and implementation for video list JSON storage in TubePodPackage/Sources/TubePodFeature/Services/PersistenceService.swift
- [ ] T012 Create NavigationService protocol and implementation for menu stack management in TubePodPackage/Sources/TubePodFeature/Services/NavigationService.swift
- [ ] T013 Create PlaybackService protocol and implementation for video playback state in TubePodPackage/Sources/TubePodFeature/Services/PlaybackService.swift
- [ ] T014 Extend YouTubeAPIService with YouTubeAPIError enum for proper error handling in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift

---

## Phase 3: US1 - Browse and Select Videos (P1)

**Goal**: Users can browse a text-based video list with keyboard navigation and blue selection highlight.

**Independent Test**: Launch app, navigate list with arrow keys, see blue highlight move, press Enter to select.

- [ ] T015 [US1] Create iPodListRowView component with text-only layout (title, channel, duration, chevron) in TubePodPackage/Sources/TubePodFeature/Views/Components/iPodListRowView.swift
- [ ] T016 [US1] Refactor VideoListView to use iPodListRowView with full-width blue selection bar (#3478F6) in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift
- [ ] T017 [US1] Add .focusable() and keyboard navigation (↑↓ arrows) to VideoListView in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift
- [ ] T018 [US1] Add hover state (subtle highlight distinct from selection) to iPodListRowView in TubePodPackage/Sources/TubePodFeature/Views/Components/iPodListRowView.swift
- [ ] T019 [US1] Implement 50ms response time for selection changes with immediate visual feedback in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift
- [ ] T020 [US1] Add Enter key handler to play selected video in VideoListView in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift

---

## Phase 4: US2 - Watch Video with Minimal Controls (P1)

**Goal**: Users can watch videos with clean playback, keyboard control, and auto-hiding controls.

**Independent Test**: Play video, press Space to pause/resume, press ←/→ to seek, idle 3s to see controls fade.

- [ ] T021 [US2] Update VideoPlayerView to fill designated player area with YouTube embed in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [ ] T022 [US2] Add Space key handler for play/pause toggle in VideoPlayerView in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [ ] T023 [US2] Add ←/→ arrow key handlers for 10-second seek in VideoPlayerView in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [ ] T024 [US2] Implement 3-second idle timer to fade overlay controls in VideoPlayerView in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [ ] T025 [US2] Add mouse movement detection to show controls on hover in VideoPlayerView in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [ ] T026 [US2] Connect VideoPlayerView to PlaybackService for state management in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift

---

## Phase 5: US3 - YouTube Account Integration (P1)

**Goal**: Users can sign in with Google OAuth and access their YouTube subscriptions, library, and playlists.

**Independent Test**: Sign in with YouTube account, verify subscriptions appear, navigate to Library.

- [ ] T027 [US3] Create AuthService with ASWebAuthenticationSession OAuth flow in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [ ] T028 [US3] Implement Google OAuth PKCE flow (authorization URL, token exchange) in AuthService in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [ ] T029 [US3] Add token refresh logic with 5-minute pre-expiry refresh in AuthService in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [ ] T030 [US3] Create SignInView with sign-in button and loading state in TubePodPackage/Sources/TubePodFeature/Views/SignInView.swift
- [ ] T031 [US3] Extend YouTubeAPIService with fetchSubscriptions() endpoint in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T032 [US3] Extend YouTubeAPIService with fetchPlaylists() endpoint in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T033 [US3] Extend YouTubeAPIService with fetchLikedVideos() and fetchWatchLater() endpoints in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T034 [US3] Extend YouTubeAPIService with fetchChannelVideos(channelId:) endpoint in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T035 [US3] Extend YouTubeAPIService with fetchPlaylistVideos(playlistId:) endpoint in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T036 [US3] Create ChannelListView for displaying subscribed channels in TubePodPackage/Sources/TubePodFeature/Views/ChannelListView.swift
- [ ] T037 [US3] Add sign-out functionality with token cleanup in AuthService in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [ ] T038 [US3] Register URL scheme com.tubepod.app:/oauth2redirect in Info.plist in TubePod/Info.plist

---

## Phase 6: US5 - Hierarchical Menu Navigation (P1)

**Goal**: Users can navigate the iPod-style menu hierarchy with slide animations.

**Independent Test**: Navigate Home → Subscriptions → Channel → Videos, press Escape to go back through each level.

- [ ] T039 [US5] Create MenuView with home menu items (Home, Subscriptions, Library, Trending, Search) in TubePodPackage/Sources/TubePodFeature/Views/MenuView.swift
- [ ] T040 [US5] Implement 250ms slide-left animation for drill-down navigation in NavigationService in TubePodPackage/Sources/TubePodFeature/Services/NavigationService.swift
- [ ] T041 [US5] Implement 250ms slide-right animation for back navigation in NavigationService in TubePodPackage/Sources/TubePodFeature/Services/NavigationService.swift
- [ ] T042 [US5] Add chevron (>) indicator to menu items that have submenus in MenuView in TubePodPackage/Sources/TubePodFeature/Views/MenuView.swift
- [ ] T043 [US5] Create LibraryMenuView with items (History, Watch Later, Liked Videos, Playlists) in TubePodPackage/Sources/TubePodFeature/Views/LibraryMenuView.swift
- [ ] T044 [US5] Refactor MainContentView to use NavigationService for view routing in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T045 [US5] Implement state restoration when navigating back (preserve selection, scroll position) in NavigationService in TubePodPackage/Sources/TubePodFeature/Services/NavigationService.swift
- [ ] T046 [US5] Add Escape key handler for back navigation globally in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T047 [US5] Add Cmd+[ shortcut for back navigation in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift

---

## Phase 7: US6 - Keyboard-First Operation (P2)

**Goal**: All common actions are achievable via keyboard shortcuts.

**Independent Test**: Perform navigate, select, play, pause, seek, back operations using only keyboard.

- [ ] T048 [US6] Add Cmd+H shortcut to navigate to Home menu in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T049 [US6] Add Cmd+F shortcut to focus search in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T050 [US6] Add Cmd+V shortcut to paste URL and load video in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T051 [US6] Create keyboard shortcut reference view accessible via Cmd+? in TubePodPackage/Sources/TubePodFeature/Views/KeyboardShortcutsView.swift
- [ ] T052 [US6] Ensure all shortcuts work when app is focused but specific view is not in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T053 [US6] Add .commands modifier with Playback menu (Play/Pause, Skip Forward, Skip Back) in TubePod/TubePodApp.swift

---

## Phase 8: US8 - Search Videos (P2)

**Goal**: Users can search YouTube and see results in the same list format.

**Independent Test**: Activate search, type query, press Enter, see results, select result to play.

- [ ] T054 [US8] Create SearchView with text input field and search button in TubePodPackage/Sources/TubePodFeature/Views/SearchView.swift
- [ ] T055 [US8] Connect SearchView to YouTubeAPIService.searchVideos() in TubePodPackage/Sources/TubePodFeature/Views/SearchView.swift
- [ ] T056 [US8] Display search results using VideoListView component in SearchView in TubePodPackage/Sources/TubePodFeature/Views/SearchView.swift
- [ ] T057 [US8] Add Escape key to dismiss search and restore previous content in SearchView in TubePodPackage/Sources/TubePodFeature/Views/SearchView.swift
- [ ] T058 [US8] Add 300ms debounce for search-as-you-type in SearchView in TubePodPackage/Sources/TubePodFeature/Views/SearchView.swift
- [ ] T059 [US8] Add search to MenuNode navigation as .search(query:results:) in TubePodPackage/Sources/TubePodFeature/Models/MenuNode.swift

---

## Phase 9: US4 - Add Videos via URL Paste (P3)

**Goal**: Users can paste YouTube URLs to quickly load and play videos.

**Independent Test**: Copy YouTube URL, press Cmd+V in TubePod, verify video loads.

- [ ] T060 [US4] Implement URL extraction from clipboard for youtube.com/watch, youtu.be, and embed formats in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T061 [US4] Fetch video metadata via oEmbed when URL is pasted in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T062 [US4] Add pasted video to persisted video list via PersistenceService in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T063 [US4] Show brief error toast for invalid URLs in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift

---

## Phase 10: US7 - Now Playing Bar (P3)

**Goal**: Persistent Now Playing bar shows current playback and allows quick access to player.

**Independent Test**: Play video, navigate to menu, verify Now Playing bar shows, click to return to player.

- [ ] T064 [US7] Create NowPlayingBar component with title, channel, progress bar in TubePodPackage/Sources/TubePodFeature/Views/NowPlayingBar.swift
- [ ] T065 [US7] Connect NowPlayingBar to PlaybackService for state in TubePodPackage/Sources/TubePodFeature/Views/NowPlayingBar.swift
- [ ] T066 [US7] Implement 1Hz progress bar updates during playback in NowPlayingBar in TubePodPackage/Sources/TubePodFeature/Views/NowPlayingBar.swift
- [ ] T067 [US7] Add tap gesture to navigate to full player view in NowPlayingBar in TubePodPackage/Sources/TubePodFeature/Views/NowPlayingBar.swift
- [ ] T068 [US7] Add NowPlayingBar as persistent overlay at bottom of MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T069 [US7] Hide NowPlayingBar when no video is playing or show "Nothing Playing" state in NowPlayingBar in TubePodPackage/Sources/TubePodFeature/Views/NowPlayingBar.swift

---

## Phase 11: Polish & Cross-Cutting Concerns

**Goal**: Error handling, edge cases, performance, and final refinements.

- [ ] T070 Add empty state view ("No videos. Sign in to browse your subscriptions.") in VideoListView in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift
- [ ] T071 Add offline indicator and cached data display when network unavailable in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T072 Add unavailable video indicator (grayed out, error icon) in iPodListRowView in TubePodPackage/Sources/TubePodFeature/Views/Components/iPodListRowView.swift
- [ ] T073 Implement lazy loading for long video lists (>50 items) in VideoListView in TubePodPackage/Sources/TubePodFeature/Views/VideoListView.swift
- [ ] T074 Add 5-minute in-memory cache for API responses in YouTubeAPIService in TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [ ] T075 Ensure window resizing works from 400×500 to 1200×900 without layout breakage in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T076 Add user-friendly error messages for all YouTubeAPIError cases in MainContentView in TubePodPackage/Sources/TubePodFeature/Views/MainContentView.swift
- [ ] T077 Add local watch history tracking via PersistenceService.addHistoryEntry() on video play in PlaybackService in TubePodPackage/Sources/TubePodFeature/Services/PlaybackService.swift

---

## Dependencies

```
Phase 1 (Setup)
     ↓
Phase 2 (Foundation)
     ↓
  ┌──┴──┬──────┬──────┐
  ↓     ↓      ↓      ↓
US1   US3    US5   (parallel P1 stories)
  ↓     ↓      ↓
US2   US8    US6    (depends on respective P1)
  ↓           ↓
US4, US7   (depends on US1/US2)
     ↓
Phase 11 (Polish)
```

## Parallel Execution Opportunities

**Phase 1** (all T002-T009 can run in parallel - different files)

**Phase 3 (US1)**: T015, T018 can run parallel to T016-T017

**Phase 5 (US3)**: T030 (SignInView) parallel to T031-T035 (API endpoints)

**Phase 6 (US5)**: T039, T042, T043 parallel to T040-T041 (animations)

**Phase 8 (US8)**: T054-T055 parallel to T058-T059

---

## Implementation Strategy

### MVP (Minimum Viable Product)
Complete Phases 1-4 (Setup, Foundation, US1, US2) for core browse-and-play experience with sample videos.

### Iteration 1
Add US3 (YouTube integration) and US5 (navigation) for authenticated browsing.

### Iteration 2
Add US6 (keyboard shortcuts) and US8 (search) for power user features.

### Iteration 3
Add US4 (URL paste), US7 (Now Playing bar), and Phase 11 polish.

---

## Task Statistics

| Category | Count |
|----------|-------|
| Total Tasks | 77 |
| Setup (Phase 1) | 9 |
| Foundation (Phase 2) | 5 |
| US1 - Browse/Select | 6 |
| US2 - Playback | 6 |
| US3 - Auth Integration | 12 |
| US5 - Navigation | 9 |
| US6 - Keyboard | 6 |
| US8 - Search | 6 |
| US4 - URL Paste | 4 |
| US7 - Now Playing | 6 |
| Polish | 8 |
| Parallelizable [P] | 8 |
