# Feature Specification: YouTube Account Login

**Feature Branch**: `004-youtube-login`
**Created**: 2026-01-22
**Status**: Draft
**Input**: User description: "Youtube account login - want to be able to login to the player and view my youtube subscription content"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Sign In to YouTube Account (Priority: P1)

As a TubePod user, I want to sign in to my YouTube/Google account so that I can access my personalized content including subscriptions, playlists, and watch history.

**Why this priority**: This is the foundational capability that enables all other subscription-related features. Without authentication, users cannot access any personalized YouTube content.

**Independent Test**: Can be fully tested by clicking a "Sign In" button, completing Google OAuth flow, and seeing confirmation of successful login with account name/avatar displayed.

**Acceptance Scenarios**:

1. **Given** the user is not signed in, **When** they click the "Sign In" button, **Then** a Google sign-in window opens allowing them to authenticate
2. **Given** the user is in the sign-in flow, **When** they successfully authenticate with Google, **Then** the app shows their account name and profile picture
3. **Given** the user has previously signed in, **When** they reopen the app, **Then** they remain signed in without needing to re-authenticate
4. **Given** the user is signing in, **When** they cancel the authentication flow, **Then** they return to the app in a signed-out state without errors

---

### User Story 2 - View Subscription Feed (Priority: P2)

As a signed-in user, I want to view videos from my YouTube subscriptions so that I can watch content from channels I follow.

**Why this priority**: The subscription feed is the primary reason users want to sign in. This delivers the core value of accessing personalized content.

**Independent Test**: Can be tested by signing in, navigating to a "Subscriptions" section, and verifying that videos from subscribed channels appear in the list.

**Acceptance Scenarios**:

1. **Given** the user is signed in, **When** they navigate to the Subscriptions view, **Then** they see a list of recent videos from their subscribed channels
2. **Given** the user is viewing subscriptions, **When** they scroll through the list, **Then** additional videos load as they scroll
3. **Given** the user is signed in with no subscriptions, **When** they view the Subscriptions section, **Then** they see a helpful message explaining how to subscribe to channels
4. **Given** the user is not signed in, **When** they try to access Subscriptions, **Then** they are prompted to sign in first

---

### User Story 3 - Sign Out of Account (Priority: P3)

As a signed-in user, I want to sign out of my YouTube account so that I can protect my privacy or switch to a different account.

**Why this priority**: Essential for account management and privacy, but secondary to the core sign-in and content viewing functionality.

**Independent Test**: Can be tested by signing in, clicking "Sign Out", and verifying the app returns to a signed-out state with no personalized content visible.

**Acceptance Scenarios**:

1. **Given** the user is signed in, **When** they click "Sign Out", **Then** they are signed out and returned to the default app state
2. **Given** the user has signed out, **When** they try to access subscriptions, **Then** they are prompted to sign in
3. **Given** the user signs out, **When** they later sign back in, **Then** their subscriptions and preferences are still available (from YouTube's cloud storage)

---

### Edge Cases

- What happens when the user's Google session expires? The app should detect this and prompt for re-authentication.
- How does the system handle network errors during sign-in? Display a user-friendly error message with retry option.
- What happens if YouTube API returns an error while fetching subscriptions? Show error state with refresh option.
- What happens when the user denies required permissions during OAuth? Explain why permissions are needed and allow retry.
- How does the app behave offline after previous sign-in? Show cached subscription list if available, or offline indicator.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide a YouTube icon in the title bar (right side, next to video count) that initiates sign-in when not authenticated, or shows account options when authenticated
- **FR-002**: System MUST use OAuth 2.0 for authentication with YouTube/Google accounts
- **FR-003**: System MUST securely store authentication tokens for persistent login sessions
- **FR-004**: System MUST display the user's profile name and avatar when signed in
- **FR-005**: System MUST provide a "Sign Out" option when the user is authenticated
- **FR-006**: System MUST fetch and display the user's YouTube subscription feed when signed in
- **FR-007**: System MUST support pagination/infinite scroll for subscription feed
- **FR-008**: System MUST handle token refresh automatically without requiring user intervention
- **FR-009**: System MUST clear all stored credentials when the user signs out
- **FR-010**: System MUST gracefully handle authentication failures with user-friendly error messages
- **FR-011**: System MUST display YouTube trending/popular videos (top 100) when user is not signed in
- **FR-012**: System MUST periodically refresh the trending videos list to keep content current
- **FR-013**: System MUST provide a segmented control below the title bar to switch between Trending and Subscriptions feeds
- **FR-014**: System MUST show the segmented control even when signed out, with Subscriptions segment disabled/grayed as a discovery mechanism

### Key Entities

- **User Session**: Represents the authenticated state including OAuth tokens, user profile info (name, avatar URL), and session expiry
- **Subscription Feed**: Collection of videos from the user's subscribed channels, with metadata (title, channel, thumbnail, duration)
- **Subscribed Channel**: A YouTube channel the user follows, with channel name and ID
- **Trending Feed**: Collection of popular/trending YouTube videos shown to non-authenticated users (top 100, periodically refreshed)

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can complete the sign-in flow in under 30 seconds (excluding time spent entering Google credentials)
- **SC-002**: Subscription feed loads and displays first videos within 3 seconds after navigation
- **SC-003**: User remains signed in across app restarts without needing to re-authenticate
- **SC-004**: Sign-out completes and returns user to signed-out state within 1 second
- **SC-005**: 95% of authentication attempts succeed on first try when user has valid Google credentials

## Clarifications

### Session 2026-01-22

- Q: Where should the sign-in option appear in the compact iPod interface? → A: Small YouTube icon in title bar (right side, next to video count)
- Q: What content should users see when not signed in? → A: Real YouTube trending/popular videos (top 100, constantly updated) - app works without login
- Q: How should signed-in users switch between Trending and Subscriptions feeds? → A: Small segmented control below title bar (two segments: Trending / Subscriptions)
- Q: Should segmented control be visible when signed out? → A: Yes, show with Subscriptions segment disabled/grayed (visible discovery for sign-in benefit)

## Assumptions

- Users have existing Google/YouTube accounts they want to use
- The app will use YouTube Data API v3 for fetching subscription content
- OAuth credentials will be obtained through Google Cloud Console
- Token storage will use macOS Keychain for secure credential persistence
- Network connectivity is required for initial authentication and fetching subscription content
