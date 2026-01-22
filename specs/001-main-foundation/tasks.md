# Tasks: TubePod Main Foundation

**Input**: Design documents from `/specs/001-main-foundation/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/

**Tests**: Tests are NOT explicitly requested in the feature specification. Test tasks are omitted.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story?] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1-US6)
- Include exact file paths in descriptions

## Path Conventions

- **macOS app**: `TubePod/` for source, `TubePodTests/` for tests
- Paths follow plan.md structure

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Xcode project initialization and basic structure

- [ ] T001 Create Xcode project "TubePod" with SwiftUI App lifecycle, macOS 13.0 deployment target
- [ ] T002 [P] Configure App Sandbox capability with outgoing network connections in TubePod.entitlements
- [ ] T003 [P] Add WKAppBoundDomains to Info.plist: youtube.com, www.youtube.com, accounts.google.com
- [ ] T004 [P] Create folder structure: TubePod/Views/, TubePod/WebView/, TubePod/Services/, TubePod/Resources/Styles/
- [ ] T005 [P] Add Assets.xcassets with placeholder app icon and color definitions (SelectionBlue: #3478F6)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**CRITICAL**: No user story work can begin until this phase is complete

- [ ] T006 Create AppState.swift as ObservableObject with currentURL, isPlaying, currentVideoInfo, appearanceMode, windowConfigs
- [ ] T007 [P] Create VideoInfo.swift struct with videoId, title, channelName, currentTime, duration, isPaused
- [ ] T008 [P] Create WindowConfig.swift struct with frame (NSRect), isFloating, isVisible and Codable conformance
- [ ] T009 [P] Create AppearanceMode.swift enum with light/dark cases and rawValue String conformance
- [ ] T010 Implement PreferencesManager.swift in TubePod/Services/ for UserDefaults load/save of WindowConfig and AppearanceMode
- [ ] T011 Create TubePodApp.swift @main entry point with Window scenes for main and miniplayer, inject AppState as environmentObject
- [ ] T012 Create AppDelegate.swift with NSApplicationDelegateAdaptor for window management hooks

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Launch App and View YouTube Content (Priority: P1)

**Goal**: User launches TubePod and sees YouTube home page with text-first styling (thumbnails hidden)

**Independent Test**: Launch app, verify YouTube loads within 5 seconds, video list displays as text only

### Implementation for User Story 1

- [ ] T013 [US1] Create YouTubeWebView.swift NSViewRepresentable in TubePod/WebView/ with WKWebView configuration
- [ ] T014 [US1] Configure WKWebViewConfiguration with allowsInlineMediaPlayback, mediaTypesRequiringUserActionForPlayback = []
- [ ] T015 [US1] Create WebViewCoordinator.swift in TubePod/WebView/ implementing WKNavigationDelegate
- [ ] T016 [US1] Add WKUserContentController setup in YouTubeWebView for CSS injection
- [ ] T017 [US1] Create CSSInjector.swift in TubePod/WebView/ with homePageCSS() function
- [ ] T018 [US1] Write light-mode.css in TubePod/Resources/Styles/ with home page text-list styling (hide ytd-thumbnail, yt-thumbnail-view-model)
- [ ] T019 [US1] Add CSS rules to hide Shorts: [is-shorts], ytd-rich-shelf-renderer[is-shorts], ytd-reel-shelf-renderer in light-mode.css
- [ ] T020 [US1] Add CSS rules for iPod styling: white background, SF Pro typography, #CCCCCC hairline dividers in light-mode.css
- [ ] T021 [US1] Implement CSS injection via WKUserScript at .atDocumentEnd in CSSInjector.swift
- [ ] T022 [US1] Add MutationObserver JavaScript for CSS re-injection on SPA navigation in CSSInjector.swift
- [ ] T023 [US1] Create MainContentView.swift in TubePod/Views/ embedding YouTubeWebView
- [ ] T024 [US1] Load youtube.com URL in YouTubeWebView.makeNSView() and set custom user agent
- [ ] T025 [US1] Configure main window in TubePodApp.swift: hiddenTitleBar, defaultSize 400x700, minSize 300x400

**Checkpoint**: User Story 1 complete - app launches, loads YouTube with text-first home page styling

---

## Phase 4: User Story 2 - Hover to Preview Thumbnails (Priority: P2)

**Goal**: Thumbnails reveal on hover in a fixed preview position, one at a time

**Independent Test**: Hover over video items, verify thumbnail appears; move away, thumbnail disappears

### Implementation for User Story 2

- [ ] T026 [US2] Add hover CSS rules to light-mode.css: ytd-rich-item-renderer:hover thumbnail display:block with fixed position
- [ ] T027 [US2] Style thumbnail preview pane: position fixed, right 20px, top 50%, transform translateY(-50%), width 200px
- [ ] T028 [US2] Add box-shadow and border-radius to thumbnail preview for visual separation in light-mode.css
- [ ] T029 [US2] Ensure only one thumbnail visible via CSS specificity (no JavaScript needed)

**Checkpoint**: User Story 2 complete - hover reveals thumbnail, move away hides it

---

## Phase 5: User Story 3 - Watch Videos with Clean Interface (Priority: P2)

**Goal**: Watch page shows only video player, title, description (no sidebar, comments, recommendations)

**Independent Test**: Click any video, verify watch page has no #secondary sidebar, no comments section

### Implementation for User Story 3

- [ ] T030 [US3] Add watch page CSS to light-mode.css: hide #secondary, #related, ytd-watch-next-secondary-results-renderer
- [ ] T031 [US3] Add CSS to hide comments: ytd-comments#comments { display: none !important }
- [ ] T032 [US3] Add CSS to hide merch shelf: ytd-merch-shelf-renderer { display: none !important }
- [ ] T033 [US3] Expand video player width: #primary.ytd-watch-flexy { max-width: 100% !important }
- [ ] T034 [US3] Clean up description area: #above-the-fold { max-width: 100% !important }

**Checkpoint**: User Story 3 complete - watch page is clean, focused on video content

---

## Phase 6: User Story 4 - Sign In with Google Account (Priority: P3)

**Goal**: Users can sign into Google, session persists across app restarts

**Independent Test**: Click sign-in, complete OAuth, verify avatar appears; restart app, verify still signed in

### Implementation for User Story 4

- [ ] T035 [US4] Verify WKWebsiteDataStore.default() is used in YouTubeWebView for automatic cookie persistence
- [ ] T036 [US4] Add accounts.google.com to allowed navigation domains in WebViewCoordinator
- [ ] T037 [US4] Handle OAuth redirects in WKNavigationDelegate decidePolicyFor navigationAction
- [ ] T038 [US4] Test session persistence by ensuring no manual cookie management is needed (WKWebView handles it)

**Checkpoint**: User Story 4 complete - sign-in works, session persists automatically

---

## Phase 7: User Story 5 - Navigate with Keyboard (Priority: P3)

**Goal**: Keyboard shortcuts control playback (Space, arrows) and navigation (Cmd+H/S/Y)

**Independent Test**: Play video, press Space to pause/play, arrows to seek 10s, Cmd+H to go home

### Implementation for User Story 5

- [ ] T039 [US5] Create JSBridge.swift in TubePod/WebView/ with JavaScript code from contracts/js-bridge.md
- [ ] T040 [US5] Implement WKScriptMessageHandler in WebViewCoordinator for "tubepod" message handler
- [ ] T041 [US5] Add message parsing for videoState, navigation, error message types in WebViewCoordinator
- [ ] T042 [US5] Update AppState.currentVideoInfo from videoState messages in WebViewCoordinator
- [ ] T043 [US5] Create playback command methods in YouTubeWebView: togglePlayPause(), seek(seconds:), setVolume(_:)
- [ ] T044 [US5] Add Commands struct in TubePodApp.swift with CommandMenu for Playback
- [ ] T045 [US5] Add Space key shortcut for togglePlayPause with .keyboardShortcut(.space, modifiers: [])
- [ ] T046 [US5] Add arrow key shortcuts: rightArrow for seek(10), leftArrow for seek(-10)
- [ ] T047 [US5] Add volume shortcuts: upArrow and downArrow for volume adjustment
- [ ] T048 [US5] Add CommandMenu for Navigation with Cmd+H (home), Cmd+S (subscriptions), Cmd+Y (history)
- [ ] T049 [US5] Implement navigation methods in AppState: navigate(to url:) calling webView.load()

**Checkpoint**: User Story 5 complete - keyboard controls playback and navigation

---

## Phase 8: User Story 6 - Use Floating Mini Player (Priority: P4)

**Goal**: Floating mini-player window stays on top of other apps, position persists

**Independent Test**: Open mini-player, switch to another app, verify mini-player visible; restart, verify position restored

### Implementation for User Story 6

- [ ] T050 [US6] Create MiniPlayerView.swift in TubePod/Views/ with compact YouTubeWebView
- [ ] T051 [US6] Add mini-player Window scene in TubePodApp.swift with id "miniplayer"
- [ ] T052 [US6] Create WindowManager.swift in TubePod/Services/ for NSWindow configuration
- [ ] T053 [US6] Implement floating window setup: window.level = .floating, collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
- [ ] T054 [US6] Configure mini-player window: borderless, resizable, isMovableByWindowBackground = true
- [ ] T055 [US6] Enforce minimum size 200x150 in WindowManager for YouTube ToS compliance (FR-016)
- [ ] T056 [US6] Add window position observer in WindowManager for didMove/didResize notifications
- [ ] T057 [US6] Save WindowConfig to PreferencesManager on window move/resize
- [ ] T058 [US6] Restore window position from PreferencesManager on app launch in AppDelegate
- [ ] T059 [US6] Add Cmd+M keyboard shortcut to toggle mini-player visibility
- [ ] T060 [US6] Add Cmd+Shift+F keyboard shortcut to toggle floating mode (window.level)

**Checkpoint**: User Story 6 complete - mini-player floats, position persists

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Dark mode support, error handling, final integration

- [ ] T061 [P] Create dark-mode.css in TubePod/Resources/Styles/ with dark color palette (#1C1C1E background, #FFFFFF text)
- [ ] T062 [P] Create PreferencesView.swift in TubePod/Views/ with appearance mode toggle (light/dark)
- [ ] T063 Add Settings window scene in TubePodApp.swift with Cmd+, shortcut
- [ ] T064 Implement CSS switching in CSSInjector based on AppState.appearanceMode
- [ ] T065 Re-inject CSS when appearance mode changes via PreferencesView toggle
- [ ] T066 Add graceful error handling in WebViewCoordinator for unknown message types (log and ignore)
- [ ] T067 Add network error handling: let YouTube's native offline UI display on connectivity loss
- [ ] T068 Verify all keyboard shortcuts documented in quickstart.md work correctly
- [ ] T069 Run quickstart.md verification checklist to validate all acceptance criteria

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3-8)**: All depend on Foundational phase completion
  - US1 (Phase 3): No dependencies on other stories - **MVP**
  - US2 (Phase 4): Depends on US1 (needs home page CSS structure)
  - US3 (Phase 5): Depends on US1 (needs WebView working)
  - US4 (Phase 6): Depends on US1 (needs WebView working)
  - US5 (Phase 7): Depends on US1 + US3 (needs playback for controls)
  - US6 (Phase 8): Depends on US1 + US5 (needs playback + window management)
- **Polish (Phase 9)**: Depends on all user stories being complete

### User Story Independence

Each user story after US1 adds incremental value:

| Story | Can Deploy After? | Value Delivered |
|-------|-------------------|-----------------|
| US1 | Yes - MVP | Text-first YouTube browsing |
| US2 | Yes | Thumbnail preview on hover |
| US3 | Yes | Clean watch experience |
| US4 | Yes | Personalization + Premium |
| US5 | Yes | Keyboard-driven experience |
| US6 | Yes | Multi-tasking with mini-player |

### Parallel Opportunities

**Within Phase 1 (Setup)**:
```
T002, T003, T004, T005 can all run in parallel
```

**Within Phase 2 (Foundational)**:
```
T007, T008, T009 can run in parallel (after T006)
```

**Within Phase 3 (US1)**:
```
T017, T018 can start in parallel once T016 is complete
T019, T020 can run in parallel (CSS rules)
```

**Within Phase 9 (Polish)**:
```
T061, T062 can run in parallel
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Launch app, verify YouTube loads with text-only home page
5. Deploy/demo if ready - **This is a working MVP**

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add US1 → Test independently → Deploy (MVP!)
3. Add US2 → Test hover thumbnails → Deploy
4. Add US3 → Test clean watch page → Deploy
5. Add US4 → Test sign-in + persistence → Deploy
6. Add US5 → Test keyboard shortcuts → Deploy
7. Add US6 → Test mini-player → Deploy
8. Add Polish → Dark mode + final validation → Release

### Suggested MVP Scope

**Minimum**: Phase 1 + Phase 2 + Phase 3 (User Story 1)
- Delivers: Text-first YouTube browsing experience
- Tasks: T001-T025 (25 tasks)
- Validates: Core CSS injection approach works

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- CSS files in Resources/Styles/ allow iteration without recompilation
