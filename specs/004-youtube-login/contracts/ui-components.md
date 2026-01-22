# Contract: UI Components

**Branch**: `004-youtube-login` | **Date**: 2026-01-22

## Overview

New UI components for YouTube authentication and feed navigation.

---

## 1. YouTubeAccountButton

**File**: `TubePodPackage/Sources/TubePodFeature/Views/Components/YouTubeAccountButton.swift`

### Description

YouTube icon button in the title bar that indicates auth state and triggers sign-in/sign-out.

### Visual States

| State | Appearance | Action on Tap |
|-------|------------|---------------|
| Signed Out | YouTube icon (grayscale or muted) | Show sign-in prompt |
| Authenticating | YouTube icon with spinner overlay | Cancel (if possible) |
| Signed In | YouTube icon (full color) with avatar badge | Show account menu |

### Props

```swift
struct YouTubeAccountButton: View {
    @ObservedObject var authService: AuthService

    // Computed from authService.authState
    var isSignedIn: Bool
    var isAuthenticating: Bool
    var userAvatarURL: URL?
    var userName: String?
}
```

### Behavior

**When Signed Out**:
- Tap: Call `authService.signIn()`
- Tooltip/Accessibility: "Sign in to YouTube"

**When Signed In**:
- Tap: Show dropdown menu with:
  - User name and avatar
  - "Sign Out" button
- Tooltip/Accessibility: "YouTube account: {userName}"

### Layout

- Size: 24x24pt icon
- Position: Title bar, trailing side
- Spacing: 8pt from edge, 8pt from other controls

### YouTube Icon

Use official YouTube logo as SF Symbol alternative or bundled asset:
- Option A: SF Symbol `play.rectangle.fill` styled red
- Option B: Bundled YouTube logo asset (preferred per user request)

---

## 2. FeedSegmentControl

**File**: `TubePodPackage/Sources/TubePodFeature/Views/Components/FeedSegmentControl.swift`

### Description

Segmented control for switching between Trending and Subscriptions feeds.

### Visual States

| Auth State | Trending | Subscriptions |
|------------|----------|---------------|
| Signed Out | Enabled, selectable | Disabled, grayed out |
| Signed In | Enabled, selectable | Enabled, selectable |

### Props

```swift
struct FeedSegmentControl: View {
    @Binding var selectedFeed: FeedType
    var isSubscriptionsEnabled: Bool

    // Callback when selection changes
    var onFeedChanged: ((FeedType) -> Void)?
}
```

### Behavior

**Selection Change**:
1. Update `selectedFeed` binding
2. Call `onFeedChanged` callback
3. Trigger feed data load

**Disabled State (Subscriptions when signed out)**:
- Visual: Grayed out text/icon, no hover effect
- Interaction: Tapping shows tooltip "Sign in to view subscriptions"

### Layout

- Style: Native macOS segmented control (NSSegmentedControl via representable, or SwiftUI Picker with segmented style)
- Position: Below title bar, above video list
- Width: Centered, auto-sized to content
- Height: Standard control height (~22pt)
- Padding: 8pt vertical margins

### Accessibility

- Labels: "Trending" and "Subscriptions"
- Hint for disabled: "Sign in required"
- Announce selection changes

---

## 3. iPodContainerView Updates

**File**: `TubePodPackage/Sources/TubePodFeature/Views/iPodContainerView.swift` (existing)

### Changes Required

1. **Title Bar**: Add YouTubeAccountButton to trailing side
2. **Below Title Bar**: Add FeedSegmentControl
3. **Video List**: Switch data source based on selected feed

### Layout Hierarchy

```
iPodContainerView
├── Title Bar
│   ├── [Leading] Back button (when applicable)
│   ├── [Center] Title text
│   └── [Trailing] YouTubeAccountButton  ← NEW
├── FeedSegmentControl  ← NEW
└── Content Area
    ├── [if .trending] TrendingVideoList
    └── [if .subscriptions] SubscriptionVideoList
```

### State Management

```swift
@EnvironmentObject var appState: AppState
@ObservedObject var authService = AuthService.shared

// Derived state
var selectedFeed: FeedType { appState.selectedFeedType }
var isSubscriptionsEnabled: Bool { authService.authState.isSignedIn }
```

---

## 4. SignInPromptView

**File**: `TubePodPackage/Sources/TubePodFeature/Views/Components/SignInPromptView.swift`

### Description

Overlay shown when user selects Subscriptions while signed out, or as empty state for subscription feed.

### Content

```
┌─────────────────────────────────────┐
│                                     │
│          [YouTube Icon]             │
│                                     │
│    Sign in to see your              │
│       subscriptions                 │
│                                     │
│      [ Sign in with Google ]        │
│                                     │
└─────────────────────────────────────┘
```

### Props

```swift
struct SignInPromptView: View {
    var onSignInTapped: () -> Void
    var isLoading: Bool = false
}
```

### Behavior

- "Sign in with Google" button triggers OAuth flow
- During auth, show loading state on button
- On error, show inline error message with retry

---

## 5. Error States

### Network Error Banner

Show non-intrusive banner at top of video list:

```
┌─────────────────────────────────────┐
│ ⚠️ Couldn't load feed. [Retry]      │
└─────────────────────────────────────┘
```

### Quota Exceeded

```
┌─────────────────────────────────────┐
│ API quota exceeded. Try again       │
│ tomorrow or use trending videos.    │
└─────────────────────────────────────┘
```

---

## 6. Component Specifications

### Colors

| Element | Light Mode | Dark Mode |
|---------|------------|-----------|
| YouTube icon (signed in) | #FF0000 | #FF0000 |
| YouTube icon (signed out) | #666666 | #999999 |
| Segment selected | System accent | System accent |
| Segment disabled | #999999 | #666666 |

### Typography

| Element | Font |
|---------|------|
| Segment labels | System, 13pt, medium |
| Sign-in prompt | System, 15pt, regular |
| Error messages | System, 12pt, regular |

### Animations

| Action | Animation |
|--------|-----------|
| Feed switch | Cross-fade, 0.2s |
| Sign-in button loading | Spinner fade-in |
| Error banner | Slide down, 0.3s |
