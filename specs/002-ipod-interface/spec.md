# Feature Specification: TubePod iPod-Inspired Interface

**Feature Branch**: `002-ipod-interface`
**Created**: 2026-01-21
**Status**: Draft
**Input**: User description: "tubepod interface - the iPod classic design skill needs to take the lead with macos miniplayer expert skills to translate the design onto a modern OS. The challenge is to take the modern needs of YouTube (stripped down) and have it work with the simplicity and fluidity/mechanical interactions of the classic iPod."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Browse and Select Videos (Priority: P1)

A user opens TubePod and sees a clean, text-based list of videos. They navigate through the list using keyboard arrows (or scroll), with a distinctive blue highlight bar showing their current selection. When they press Enter or click, the selected video begins playing.

**Why this priority**: This is the core interaction loop—without browsing and selecting, the app has no purpose. The iPod's magic was making navigation feel effortless; this must work flawlessly.

**Independent Test**: Can be fully tested by launching the app, navigating a list with keyboard, and playing a video. Delivers the core value of distraction-free video selection.

**Acceptance Scenarios**:

1. **Given** a list of videos is displayed, **When** the user presses the down arrow key, **Then** the selection highlight moves to the next item with immediate visual feedback
2. **Given** a video is selected, **When** the user presses Enter, **Then** the video begins playing in the player area
3. **Given** the list is visible, **When** the user scrolls with trackpad/mouse, **Then** the list scrolls smoothly and selection remains visible
4. **Given** any video is selected, **When** the user hovers over a different video, **Then** the hovered item shows a subtle highlight distinct from the selected item

---

### User Story 2 - Watch Video with Minimal Controls (Priority: P1)

A user watches a YouTube video with only essential playback controls visible. The video fills the designated player area. Controls appear on hover/interaction and fade after inactivity. Playback can be controlled via keyboard shortcuts.

**Why this priority**: Playback is equally core to the app—users need to watch videos, not just select them. The clean viewing experience differentiates TubePod from YouTube's cluttered interface.

**Independent Test**: Can be tested by playing any video and verifying controls work, keyboard shortcuts respond, and the viewing experience is distraction-free.

**Acceptance Scenarios**:

1. **Given** a video is playing, **When** the user presses Space, **Then** playback toggles between play and pause
2. **Given** a video is playing, **When** the user presses left/right arrow, **Then** the video seeks backward/forward by 10 seconds
3. **Given** a video is playing and user is idle, **When** 3 seconds pass without interaction, **Then** any overlay controls fade out
4. **Given** a video is playing, **When** the user moves their mouse over the player, **Then** controls become visible

---

### User Story 3 - YouTube Account Integration (Priority: P1)

A user signs into TubePod with their YouTube/Google account via OAuth. Once authenticated, they can browse their subscriptions, watch history, liked videos, and playlists—all through the iPod-style interface. Their YouTube library becomes their TubePod library.

**Why this priority**: This is the core value proposition—bringing the user's existing YouTube experience into a simplified interface. Without authentication, users can't access their personalized content.

**Independent Test**: Can be tested by signing in with a YouTube account and verifying subscriptions, history, and playlists are accessible.

**Acceptance Scenarios**:

1. **Given** the user is not signed in, **When** they launch TubePod, **Then** they see a sign-in prompt or can browse limited public content
2. **Given** the user initiates sign-in, **When** they complete Google OAuth, **Then** their YouTube account is connected and subscriptions appear
3. **Given** the user is signed in, **When** they navigate to Subscriptions, **Then** they see recent videos from channels they subscribe to
4. **Given** the user is signed in, **When** they navigate to Library, **Then** they can access History, Watch Later, Liked Videos, and Playlists

---

### User Story 4 - Add Videos via URL Paste (Priority: P3)

A user copies a YouTube URL from their browser, switches to TubePod, and pastes it. The video is immediately loaded and ready to play. This provides a quick way to watch a specific video without navigating.

**Why this priority**: This is a convenience feature for power users, not the primary navigation method. Most users will browse through their subscriptions and library.

**Independent Test**: Can be tested by copying any YouTube URL, pasting into TubePod, and verifying the video loads correctly.

**Acceptance Scenarios**:

1. **Given** a valid YouTube URL is in the clipboard, **When** the user presses Cmd+V, **Then** the video is loaded and ready to play
2. **Given** an invalid URL is pasted, **When** the paste action occurs, **Then** the system shows a brief, non-intrusive error message

---

### User Story 5 - Hierarchical Menu Navigation (Priority: P1)

A user navigates through a hierarchical menu structure mirroring the iPod. The main menu contains: Home, Subscriptions, Library, Trending, and Search. Each drills down (e.g., Subscriptions → Channel → Videos, Library → History/Watch Later/Liked/Playlists → Videos).

**Why this priority**: The hierarchical drill-down is what made the iPod feel organized. It's essential for navigating the depth of YouTube content (subscriptions, playlists, channels) in a simple interface.

**Independent Test**: Can be tested by navigating into submenus and back out, verifying animations are smooth and state is preserved.

**Acceptance Scenarios**:

1. **Given** the main menu is displayed, **When** the user selects an item with a chevron (>), **Then** the view transitions with a slide-left animation to reveal the submenu
2. **Given** the user is in a submenu, **When** they press Escape or Cmd+[, **Then** the view transitions with a slide-right animation back to the parent menu
3. **Given** the user drills down multiple levels, **When** they navigate back repeatedly, **Then** each previous state is restored correctly
4. **Given** the user is in Subscriptions, **When** they select a channel, **Then** they see that channel's recent videos

---

### User Story 6 - Keyboard-First Operation (Priority: P2)

A user operates TubePod entirely via keyboard—navigating lists, selecting videos, controlling playback, and accessing menus—without touching the mouse. Every action has a discoverable keyboard shortcut.

**Why this priority**: The iPod click wheel was a form of keyboard—physical, tactile, direct. Keyboard-first operation honors this philosophy and enables power users to work efficiently.

**Independent Test**: Can be tested by performing all common actions (navigate, select, play, pause, seek, go back) using only keyboard input.

**Acceptance Scenarios**:

1. **Given** the app is focused, **When** the user presses up/down arrows, **Then** list selection moves accordingly
2. **Given** a video is selected, **When** the user presses Enter/Return, **Then** the video plays
3. **Given** any state, **When** the user presses Escape, **Then** the app navigates back or dismisses current overlay
4. **Given** the app is active, **When** the user presses Cmd+H, **Then** navigation goes to Home/Main Menu

---

### User Story 7 - Now Playing Bar (Priority: P3)

While browsing the video list, a persistent "Now Playing" bar at the bottom shows the currently playing video's title, channel, and playback progress. Clicking it reveals the full player view.

**Why this priority**: This provides context during browsing—users know what's playing without leaving the list. It mirrors the iPod's "Now Playing" screen accessible from anywhere.

**Independent Test**: Can be tested by playing a video, navigating to the list, and verifying the Now Playing bar displays correct information and responds to clicks.

**Acceptance Scenarios**:

1. **Given** a video is playing, **When** the user views the video list, **Then** a Now Playing bar appears at the bottom showing title and progress
2. **Given** the Now Playing bar is visible, **When** the user clicks it, **Then** the view transitions to the full player
3. **Given** no video is playing, **When** the user views the list, **Then** the Now Playing bar is hidden or shows "Nothing Playing"

---

### User Story 8 - Search Videos (Priority: P2)

A user types a search query to find YouTube videos. Results appear in the same list format, allowing them to browse and select from search results.

**Why this priority**: Search enables discovery beyond URL pasting. However, it requires a YouTube API key, making it a later priority than paste-based workflows.

**Independent Test**: Can be tested by entering a search query and verifying results display in the expected list format.

**Acceptance Scenarios**:

1. **Given** the user activates search (Cmd+F or clicks search), **When** they type a query and press Enter, **Then** search results appear in the video list
2. **Given** search results are displayed, **When** the user selects a result, **Then** the video plays just like any other list item
3. **Given** search is active, **When** the user presses Escape, **Then** search is dismissed and previous content restored

---

### Edge Cases

- What happens when the video list is empty? Display a centered message: "No videos. Paste a YouTube URL to get started."
- What happens when network is unavailable? Show offline indicator; cached metadata remains visible; playback fails gracefully with error message.
- What happens when user rapidly scrolls through a long list? Selection tracking remains smooth; video metadata loads lazily without blocking UI.
- What happens when a video is unavailable (deleted, private, region-blocked)? Display error in player area; item remains in list with visual indicator it's unavailable.
- What happens when user resizes the window? Layout adapts; list and player maintain proportions; minimum size prevents UI breakage.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST display videos as a vertical, text-based list with title, channel name, and duration visible for each item
- **FR-002**: System MUST show a full-width blue highlight bar (#3478F6) on the currently selected list item with white text
- **FR-003**: System MUST support keyboard navigation: arrow keys for selection, Enter to activate, Escape to go back
- **FR-004**: System MUST play YouTube videos using an official embed method that displays standard YouTube controls (ToS compliance)
- **FR-005**: System MUST support Google OAuth sign-in to access user's YouTube account (subscriptions, history, playlists)
- **FR-005a**: System MUST display user's subscriptions as a navigable list of channels
- **FR-005b**: System MUST provide access to user's Library (History, Watch Later, Liked Videos, Playlists)
- **FR-005c**: System MUST extract video metadata (title, channel, duration) when a YouTube URL is pasted
- **FR-006**: System MUST animate menu transitions with horizontal slide animations (left for drill-down, right for back)
- **FR-007**: System MUST persist the user's video list across app sessions (supports up to 200 videos)
- **FR-008**: System MUST support these keyboard shortcuts at minimum: Space (play/pause), Left/Right arrows (seek), Up/Down arrows (navigate list), Enter (select), Escape (back), Cmd+V (paste URL)
- **FR-009**: System MUST display a chevron (>) indicator on list items that open submenus
- **FR-010**: System MUST show a Now Playing bar when a video is playing and the user is viewing the list
- **FR-011**: System MUST hide thumbnails by default, displaying text-only list entries (iPod aesthetic)
- **FR-012**: System MUST support window resizing while maintaining usable proportions
- **FR-013**: System MUST provide visual feedback within 100ms for all user interactions (selection changes, button presses)

### Key Entities

- **Video**: Represents a YouTube video with ID, title, channel name, duration, and playback state. May include optional thumbnail URL for hover preview.
- **Menu**: A navigable list of items, where each item can be a Video, Channel, Playlist, a submenu link, or an action. Menus have a title and parent reference for back navigation.
- **Channel**: A YouTube channel the user subscribes to, with name, thumbnail, and recent videos.
- **Playlist**: A collection of videos (user-created or system like Watch Later, Liked Videos).
- **Playback State**: Current video, play/pause status, current time, volume. Persists during navigation.
- **User Preferences**: Window position, volume level, recent videos. Persisted locally.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can navigate from opening the app to playing a video in under 10 seconds (paste URL → play workflow)
- **SC-002**: Keyboard navigation between list items responds within 50ms (perceived as instant)
- **SC-003**: 95% of common actions (navigate, select, play, pause, seek, back) are achievable via keyboard without documentation
- **SC-004**: Menu transition animations complete in 250ms (matching classic iPod feel)
- **SC-005**: Users report the interface as "simple" or "clean" in feedback (qualitative, >80% of surveyed users)
- **SC-006**: The app window can be resized from 400×500 to 1200×900 without layout breakage
- **SC-007**: Video playback begins within 3 seconds of selection (dependent on network)
- **SC-008**: The Now Playing bar updates playback progress at least once per second during playback

## Clarifications

### Session 2026-01-21

- Q: What is the expected scale for the persisted video list? → A: Medium (up to 200 videos)
- Q: What is the primary navigation model? → A: Full YouTube integration with OAuth authentication, subscriptions, and library access - URL paste is a convenience feature, not the main workflow
- Q: What should the main menu structure be? → A: Home, Subscriptions, Library, Trending, Search (YouTube-like)

## Assumptions

- Users have a stable internet connection for YouTube playback
- Users are familiar with basic keyboard navigation patterns (arrow keys, Enter, Escape)
- The app will run on macOS 14 (Sonoma) or later
- YouTube embed playback remains available and ToS-compliant
- Users will sign in with their Google/YouTube account to access personalized content
- YouTube Data API v3 access is required for full functionality (subscriptions, history, playlists)
- The app prioritizes simplicity over feature completeness—fewer features done well
