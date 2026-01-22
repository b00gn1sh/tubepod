# Feature Specification: TubePod Main Foundation

**Feature Branch**: `001-main-foundation`
**Created**: 2026-01-21
**Status**: Draft
**Input**: User description: "001 - Main - Build out the environment and foundation for this project then start adding features."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Launch App and View YouTube Content (Priority: P1)

A user launches TubePod and sees YouTube's home page displayed in a clean, text-focused format. Thumbnails are hidden by default, showing only video titles, channel names, and metadata. The interface feels minimal and distraction-free compared to standard YouTube.

**Why this priority**: This is the core value proposition—users cannot do anything else until the app loads YouTube with the custom styling applied. This establishes the foundation for all other features.

**Independent Test**: Can be fully tested by launching the app and verifying YouTube loads with CSS injection active, delivering a text-first browsing experience.

**Acceptance Scenarios**:

1. **Given** the user has TubePod installed, **When** they launch the app for the first time, **Then** YouTube's home page loads within 5 seconds and displays video listings in a text-only format.
2. **Given** YouTube is loaded in TubePod, **When** the user scrolls through the home page, **Then** they see video titles, channel names, view counts, and durations without visible thumbnails.
3. **Given** the app is running, **When** YouTube's SPA navigation occurs (clicking between pages), **Then** the custom styling persists without requiring a page reload.

---

### User Story 2 - Hover to Preview Thumbnails (Priority: P2)

While browsing the text-only video list, a user can hover over any video item to reveal its thumbnail in a preview pane. This allows users to see what a video looks like before clicking, without cluttering the main interface.

**Why this priority**: Thumbnail preview adds critical context for video selection while maintaining the text-first philosophy. Without this, users lose important visual information about video content.

**Independent Test**: Can be tested by hovering over video items and verifying thumbnail appears in a consistent preview location.

**Acceptance Scenarios**:

1. **Given** the user is viewing the home page, **When** they hover their cursor over a video item, **Then** the video's thumbnail appears in a preview pane.
2. **Given** a thumbnail is displayed on hover, **When** the user moves their cursor away from the video item, **Then** the thumbnail disappears.
3. **Given** multiple video items are visible, **When** the user moves between items, **Then** only one thumbnail displays at a time (the currently hovered item).

---

### User Story 3 - Watch Videos with Clean Interface (Priority: P2)

A user clicks on a video and watches it on a clean watch page. Sidebar recommendations, comments, and other distractions are hidden, leaving focus on the video player, title, and description.

**Why this priority**: Equal to P2 because watching videos is the core purpose, but requires P1 (browsing) to function. A clean watch experience is essential to the "de-enshittified" promise.

**Independent Test**: Can be tested by clicking any video and verifying the watch page shows only the video player and essential info.

**Acceptance Scenarios**:

1. **Given** the user is viewing the home page, **When** they click on a video title, **Then** the watch page loads with the video player, title, channel name, and description visible.
2. **Given** the user is on a watch page, **When** they look at the page layout, **Then** they do not see sidebar recommendations, related videos below the player, or comment sections.
3. **Given** the user has a YouTube Premium account, **When** they watch a video in TubePod, **Then** ads do not play (Premium benefits work normally).

---

### User Story 4 - Sign In with Google Account (Priority: P3)

A user signs into their Google account within TubePod to access their subscriptions, watch history, and Premium benefits. The sign-in flow works the same as in a standard browser.

**Why this priority**: Authentication enables personalization and Premium features, but the app is usable for basic browsing without it.

**Independent Test**: Can be tested by clicking sign-in, completing Google OAuth flow, and verifying account-specific content appears.

**Acceptance Scenarios**:

1. **Given** the user is not signed in, **When** they click the sign-in button, **Then** Google's OAuth sign-in page loads within TubePod.
2. **Given** the user completes sign-in, **When** the auth flow finishes, **Then** they return to YouTube with their account active (avatar visible, personalized content shown).
3. **Given** the user was previously signed in, **When** they relaunch TubePod, **Then** their session persists and they remain signed in.

---

### User Story 5 - Navigate with Keyboard (Priority: P3)

A user controls video playback and navigates the app using keyboard shortcuts. Space pauses/plays, arrow keys seek and adjust volume, and command shortcuts navigate to Home, Subscriptions, and History.

**Why this priority**: Keyboard navigation enhances the iPod-like experience but is supplementary to mouse/trackpad interaction.

**Independent Test**: Can be tested by playing a video and using keyboard shortcuts to control playback and navigate.

**Acceptance Scenarios**:

1. **Given** a video is playing, **When** the user presses the Space key, **Then** the video pauses; pressing Space again resumes playback.
2. **Given** a video is playing, **When** the user presses the right arrow key, **Then** the video seeks forward.
3. **Given** the user is anywhere in the app, **When** they press Cmd+H, **Then** the app navigates to YouTube's home page.

---

### User Story 6 - Use Floating Mini Player (Priority: P4)

A user opens a floating mini-player window that stays on top of other applications. They can continue watching a video while working in other apps, with the mini-player visible in a corner of their screen.

**Why this priority**: Mini-player is a key differentiator but requires core playback (P2) to be functional first. It's an enhancement to the base experience.

**Independent Test**: Can be tested by opening mini-player mode while a video plays and verifying it floats above other apps.

**Acceptance Scenarios**:

1. **Given** a video is playing in the main window, **When** the user activates mini-player mode, **Then** a small floating window appears showing the video.
2. **Given** the mini-player is open, **When** the user switches to another application, **Then** the mini-player remains visible above the other app's windows.
3. **Given** the mini-player is open, **When** the user drags it to a new position, **Then** the window moves and remembers its position.

---

### Edge Cases

- What happens when YouTube changes its DOM structure? The app should gracefully handle missing elements without crashing, and CSS should use semantic selectors where possible.
- How does the system handle network connectivity loss? The app should display YouTube's native offline message and recover gracefully when connection returns.
- What happens if Google blocks WKWebView authentication? The app should show a clear error message directing users to sign in via Safari and explaining the limitation.
- How does the app handle YouTube's rate limiting or quota errors? Not applicable—we're loading the website, not making API calls.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST load youtube.com in an embedded web view when the app launches.
- **FR-002**: System MUST inject custom CSS into the web view that hides thumbnails by default and displays video information as a text-based list.
- **FR-003**: System MUST reveal video thumbnails when the user hovers over a video item in the list.
- **FR-004**: System MUST hide YouTube Shorts content throughout the interface.
- **FR-005**: System MUST hide sidebar recommendations and related videos on the watch page.
- **FR-006**: System MUST hide comment sections on watch pages.
- **FR-007**: System MUST persist custom styling across YouTube's single-page-app navigation without requiring manual refresh.
- **FR-008**: System MUST allow users to sign into their Google account using standard OAuth flow within the app.
- **FR-009**: System MUST persist user authentication sessions between app launches.
- **FR-010**: System MUST support YouTube Premium features (ad-free playback) when the user is signed into a Premium account.
- **FR-011**: System MUST provide keyboard shortcuts for play/pause, seek forward (10 seconds), seek backward (10 seconds), and volume control during video playback.
- **FR-012**: System MUST provide keyboard shortcuts for navigating to Home, Subscriptions, and History pages.
- **FR-013**: System MUST provide a floating mini-player window that stays above other application windows.
- **FR-014**: System MUST allow users to drag and reposition the mini-player window.
- **FR-015**: System MUST save and restore window positions and sizes between sessions.
- **FR-016**: System MUST enforce a minimum video player size of 200x200 pixels to comply with YouTube requirements.
- **FR-017**: System MUST apply iPod-inspired visual styling: white background (light mode default), SF Pro typography, hairline dividers, and blue selection highlight.
- **FR-018**: System MUST provide a user preference toggle for switching between light and dark appearance modes.

### Key Entities

- **Video Item**: A YouTube video represented in the list, containing title, channel name, duration, view count, and thumbnail URL.
- **Watch Session**: The current playback state including video ID, current time, duration, and paused/playing status.
- **User Session**: The authenticated Google account state, persisted via web view cookies and storage.
- **Window Configuration**: The position, size, and mode (main/mini-player) of each application window.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can browse YouTube content and start watching a video within 30 seconds of launching the app.
- **SC-002**: The text-based home page displays at least 10 video items visible without scrolling (on standard laptop screen).
- **SC-003**: 100% of YouTube Shorts content is hidden from the home page and navigation.
- **SC-004**: Watch page displays only the video player and essential info (no recommendations visible).
- **SC-005**: Users with YouTube Premium experience ad-free playback identical to using youtube.com in Safari.
- **SC-006**: Keyboard shortcuts respond within 100ms of key press.
- **SC-007**: Mini-player window remains visible when user switches to any other application.
- **SC-008**: User authentication persists for at least 30 days without requiring re-login (matching YouTube's standard session duration).
- **SC-009**: The app launches and becomes interactive within 3 seconds on supported hardware.
- **SC-010**: Window position and size are restored accurately (within 5 pixels) when reopening the app.

## Clarifications

### Session 2026-01-21

- Q: What is the seek distance for arrow key shortcuts? → A: 10 seconds per press (YouTube default)
- Q: Should the app support dark mode? → A: User toggle in app preferences (manual light/dark switch)

## Assumptions

- Users are running macOS 13.0 (Ventura) or later.
- Users have an active internet connection when using the app.
- YouTube's current DOM structure using semantic selectors like `#secondary`, `[is-shorts]`, and `#comments` will remain reasonably stable.
- WKWebView will continue to support cookie persistence and Google OAuth flows.
- Users understand this app provides a customized view of youtube.com, not a replacement service.
- Distribution will be direct (notarized DMG) rather than through the Mac App Store initially.
