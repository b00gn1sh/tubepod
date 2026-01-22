# Tasks: YouTube Account Login

**Input**: Design documents from `/specs/004-youtube-login/`
**Prerequisites**: plan.md ✅, spec.md ✅, research.md ✅, data-model.md ✅, contracts/ ✅

**Tests**: Not requested in specification. Manual testing per quickstart.md.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Project root**: `TubePodPackage/Sources/TubePodFeature/`
- **Models**: `TubePodPackage/Sources/TubePodFeature/Models/`
- **Services**: `TubePodPackage/Sources/TubePodFeature/Services/`
- **Views**: `TubePodPackage/Sources/TubePodFeature/Views/`
- **Components**: `TubePodPackage/Sources/TubePodFeature/Views/Components/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project configuration and OAuth prerequisites

- [x] T001 Register custom URL scheme `com.tubepod.auth` in TubePod/Info.plist for OAuth callback
- [x] T002 Create Config/Secrets.swift (gitignored) for Google OAuth Client ID storage
- [x] T003 [P] Add YouTube logo asset to TubePod/Assets.xcassets for account button icon
- [x] T004 [P] Create FeedType enum in TubePodPackage/Sources/TubePodFeature/Models/FeedType.swift

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core models and service infrastructure that ALL user stories depend on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [x] T005 Extend AuthState with avatarURL property in TubePodPackage/Sources/TubePodFeature/Models/AuthState.swift
- [x] T006 [P] Create OAuthTokens model in TubePodPackage/Sources/TubePodFeature/Models/OAuthTokens.swift
- [x] T007 [P] Create GoogleUserInfo model in TubePodPackage/Sources/TubePodFeature/Models/GoogleUserInfo.swift
- [x] T008 Create AuthService protocol and base class in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [x] T009 Implement PKCE helper methods (code verifier, code challenge) in AuthService
- [x] T010 Extend AppState with selectedFeedType and authService reference in TubePodPackage/Sources/TubePodFeature/Models/AppState.swift

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Sign In to YouTube Account (Priority: P1) 🎯 MVP

**Goal**: Enable users to authenticate with their YouTube/Google account via OAuth 2.0

**Independent Test**: Click YouTube icon → Complete Google OAuth → See signed-in state with user name displayed

### Implementation for User Story 1

- [x] T011 [US1] Implement signIn() method with ASWebAuthenticationSession in TubePodPackage/Sources/TubePodFeature/Services/AuthService.swift
- [x] T012 [US1] Implement token exchange (authorization code → tokens) in AuthService
- [x] T013 [US1] Implement fetchUserInfo() to get Google profile after sign-in in AuthService
- [x] T014 [US1] Integrate KeychainService for token storage in AuthService sign-in flow
- [x] T015 [US1] Implement refreshTokenIfNeeded() for automatic token refresh in AuthService
- [x] T016 [US1] Implement getValidAccessToken() helper in AuthService
- [x] T017 [US1] Implement restoreSession() for app launch token restoration in AuthService
- [x] T018 [P] [US1] Create YouTubeAccountButton view in TubePodPackage/Sources/TubePodFeature/Views/Components/YouTubeAccountButton.swift
- [x] T019 [US1] Implement signed-out state (grayscale icon, tap to sign in) in YouTubeAccountButton
- [x] T020 [US1] Implement authenticating state (spinner overlay) in YouTubeAccountButton
- [x] T021 [US1] Implement signed-in state (colored icon, user avatar badge) in YouTubeAccountButton
- [x] T022 [US1] Add YouTubeAccountButton to title bar in TubePodPackage/Sources/TubePodFeature/Views/iPodContainerView.swift
- [x] T023 [US1] Handle auth errors with user-friendly messages in YouTubeAccountButton
- [x] T024 [US1] Call restoreSession() on app launch in AppDelegate or App entry point

**Checkpoint**: User can sign in to YouTube, see their name, and remain signed in across app restarts

---

## Phase 4: User Story 2 - View Subscription Feed (Priority: P2)

**Goal**: Display videos from user's subscribed YouTube channels

**Independent Test**: Sign in → Select "Subscriptions" segment → See list of videos from subscribed channels

### Models for User Story 2

- [x] T025 [P] [US2] Create Subscription model in TubePodPackage/Sources/TubePodFeature/Models/Subscription.swift
- [x] T026 [P] [US2] Create SubscriptionFeed model in TubePodPackage/Sources/TubePodFeature/Models/SubscriptionFeed.swift
- [x] T027 [US2] Add SubscriptionsListResponse and related API response models to TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift
- [x] T028 [US2] Add PlaylistItemsResponse and related API response models to YouTubeAPIService.swift

### API Methods for User Story 2

- [x] T029 [US2] Implement fetchSubscriptions(accessToken:) in YouTubeAPIService with pagination
- [x] T030 [US2] Implement fetchChannelUploads(channelId:accessToken:) in YouTubeAPIService
- [x] T031 [US2] Implement fetchSubscriptionFeed(subscriptions:accessToken:) with parallel fetching in YouTubeAPIService
- [x] T032 [US2] Update fetchTrendingVideos() to support 100 videos with pagination in YouTubeAPIService
- [x] T033 [US2] Add subscription feed caching (30-min TTL) to YouTubeAPIService

### UI Components for User Story 2

- [x] T034 [P] [US2] Create FeedSegmentControl view in TubePodPackage/Sources/TubePodFeature/Views/Components/FeedSegmentControl.swift
- [x] T035 [US2] Implement enabled/disabled states for Subscriptions segment based on auth state in FeedSegmentControl
- [x] T036 [US2] Add FeedSegmentControl below title bar in iPodContainerView.swift
- [x] T037 [US2] Add subscriptionFeed property to AppState for state management
- [x] T038 [US2] Implement feed switching logic in iPodContainerView (trending ↔ subscriptions)
- [x] T039 [P] [US2] Create SignInPromptView for empty subscription state in TubePodPackage/Sources/TubePodFeature/Views/Components/SignInPromptView.swift
- [x] T040 [US2] Create NoSubscriptionsView for users with no subscriptions in TubePodPackage/Sources/TubePodFeature/Views/Components/NoSubscriptionsView.swift
- [x] T041 [US2] Display subscription videos in existing video list component
- [x] T042 [US2] Add loading state while fetching subscription feed
- [x] T043 [US2] Handle feed loading errors with retry option

**Checkpoint**: Signed-in users can view and scroll through their subscription feed

---

## Phase 5: User Story 3 - Sign Out of Account (Priority: P3)

**Goal**: Allow users to sign out and return to default app state

**Independent Test**: Sign in → Click YouTube icon → Click "Sign Out" → See signed-out state, Subscriptions disabled

### Implementation for User Story 3

- [x] T044 [US3] Implement signOut() method in AuthService (clear Keychain, reset state)
- [x] T045 [US3] Clear subscription cache on sign out in AuthService or YouTubeAPIService
- [x] T046 [US3] Add account dropdown menu with Sign Out option to YouTubeAccountButton
- [x] T047 [US3] Auto-switch to Trending feed when signing out while on Subscriptions
- [x] T048 [US3] Clear user profile from UserDefaults on sign out

**Checkpoint**: User can sign out, app returns to default state, can sign back in

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [x] T049 [P] Add accessibility labels to YouTubeAccountButton and FeedSegmentControl
- [x] T050 [P] Add keyboard shortcut for feed switching (e.g., Cmd+1/Cmd+2)
- [x] T051 Handle quota exceeded errors with user-friendly message across all API calls
- [x] T052 Add periodic trending feed refresh (15-minute interval) when on Trending tab
- [x] T053 Implement graceful degradation when offline (show cached data with timestamp)
- [ ] T054 Run quickstart.md manual validation (all 10 test cases)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational - can start after T010
- **User Story 2 (Phase 4)**: Depends on Foundational AND User Story 1 (needs AuthService for tokens)
- **User Story 3 (Phase 5)**: Depends on User Story 1 (needs AuthService signOut, YouTubeAccountButton)
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

```
Phase 1: Setup
    │
    ▼
Phase 2: Foundational (T005-T010)
    │
    ▼
Phase 3: User Story 1 - Sign In (T011-T024) ← MVP
    │
    ├──────────────────┐
    ▼                  ▼
Phase 4: US2        Phase 5: US3
View Subscriptions  Sign Out
(T025-T043)         (T044-T048)
    │                  │
    └──────────────────┘
             │
             ▼
    Phase 6: Polish (T049-T054)
```

### Within Each User Story

- Models before services
- Services before UI components
- Core implementation before integration
- Error handling last

### Parallel Opportunities

**Phase 1** (can run together):
- T003 (YouTube asset) and T004 (FeedType enum)

**Phase 2** (can run together after T005):
- T006 (OAuthTokens) and T007 (GoogleUserInfo)

**Phase 3** (can run together):
- T018 (YouTubeAccountButton) with T011-T017 (AuthService implementation)

**Phase 4** (can run together):
- T025 (Subscription model) and T026 (SubscriptionFeed model)
- T034 (FeedSegmentControl) and T039 (SignInPromptView)

**Phase 6** (can run together):
- T049 (accessibility) and T050 (keyboard shortcuts)

---

## Parallel Example: User Story 2 Models

```bash
# Launch all models for User Story 2 together:
Task: "Create Subscription model in .../Models/Subscription.swift"
Task: "Create SubscriptionFeed model in .../Models/SubscriptionFeed.swift"

# Then proceed to API methods (sequential):
Task: "Add SubscriptionsListResponse to YouTubeAPIService.swift"
Task: "Implement fetchSubscriptions in YouTubeAPIService"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T004)
2. Complete Phase 2: Foundational (T005-T010)
3. Complete Phase 3: User Story 1 (T011-T024)
4. **STOP and VALIDATE**: Test sign-in flow end-to-end
5. Deploy/demo if ready - users can sign in even without subscriptions view

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add User Story 1 → **MVP: Users can sign in!**
3. Add User Story 2 → Users can view subscriptions
4. Add User Story 3 → Users can sign out
5. Add Polish → Production-ready

### Task Summary

| Phase | Story | Task Count | Parallel Tasks |
|-------|-------|------------|----------------|
| 1 | Setup | 4 | 2 |
| 2 | Foundational | 6 | 2 |
| 3 | US1 - Sign In | 14 | 1 |
| 4 | US2 - Subscriptions | 19 | 4 |
| 5 | US3 - Sign Out | 5 | 0 |
| 6 | Polish | 6 | 2 |
| **Total** | | **54** | **11** |

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- No automated tests per spec - use quickstart.md for manual validation
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
