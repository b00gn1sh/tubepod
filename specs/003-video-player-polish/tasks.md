# Tasks: Video Player Polish

**Input**: Design documents from `/specs/003-video-player-polish/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/window-services.md

**Tests**: Manual UI testing per quickstart.md. No automated tests requested.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3, US4)
- Include exact file paths in descriptions

## Path Conventions

- **Package**: `TubePodPackage/Sources/TubePodFeature/`
- **Models**: `TubePodPackage/Sources/TubePodFeature/Models/`
- **Services**: `TubePodPackage/Sources/TubePodFeature/Services/`
- **Views**: `TubePodPackage/Sources/TubePodFeature/Views/`
- **Components**: `TubePodPackage/Sources/TubePodFeature/Views/Components/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add shared models and constants needed by all user stories

- [x] T001 Add WindowConstants struct with sizes/timing in TubePodPackage/Sources/TubePodFeature/Models/WindowConfig.swift
- [x] T002 [P] Create WindowMode enum (list/video) in TubePodPackage/Sources/TubePodFeature/Models/WindowConfig.swift
- [x] T003 [P] Create SnapEdge enum (none/edges/corners) in TubePodPackage/Sources/TubePodFeature/Models/WindowConfig.swift
- [x] T004 [P] Create WindowMorphState struct in TubePodPackage/Sources/TubePodFeature/Models/WindowMorphState.swift
- [x] T005 [P] Create SnapZone struct in TubePodPackage/Sources/TubePodFeature/Models/WindowMorphState.swift
- [x] T006 [P] Create ControlsState struct in TubePodPackage/Sources/TubePodFeature/Models/WindowMorphState.swift

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Create SnappableWindow subclass that all features depend on

**⚠️ CRITICAL**: User Story 1 (morphing) requires window subclass to coordinate animations

- [x] T007 Create SnappableWindow NSWindow subclass in TubePodPackage/Sources/TubePodFeature/AppDelegate.swift
- [x] T008 Add morphService and snapService properties to SnappableWindow
- [x] T009 Update AppDelegate.createMainWindow() to use SnappableWindow instead of NSWindow
- [x] T010 Add WindowMorphServiceProtocol in TubePodPackage/Sources/TubePodFeature/Services/WindowMorphService.swift
- [x] T011 Add EdgeSnapServiceProtocol in TubePodPackage/Sources/TubePodFeature/Services/EdgeSnapService.swift
- [x] T012 Verify app still builds and launches with SnappableWindow

**Checkpoint**: Foundation ready - window subclass in place, service protocols defined

---

## Phase 3: User Story 1 - Morphing Window Transition (Priority: P1) 🎯 MVP

**Goal**: Window smoothly morphs from 320x548 list to 640x400 video player on play

**Independent Test**: Double-click video → window animates to 16:9, back button → animates back to list

### Implementation for User Story 1

- [x] T013 [US1] Implement WindowMorphService class with morphToVideo() in TubePodPackage/Sources/TubePodFeature/Services/WindowMorphService.swift
- [x] T014 [US1] Implement morphToList() method in WindowMorphService
- [x] T015 [US1] Implement calculateTargetFrame() based on snap edge in WindowMorphService
- [x] T016 [US1] Add NSAnimationContext animation logic (400ms easeInOut) in WindowMorphService
- [x] T017 [US1] Initialize WindowMorphService in AppDelegate and connect to SnappableWindow
- [x] T018 [US1] Update iPodContainerView to call morphToVideo() on video play in TubePodPackage/Sources/TubePodFeature/Views/iPodContainerView.swift
- [x] T019 [US1] Update iPodContainerView to call morphToList() on back button
- [x] T020 [US1] Update iPodContainerView frame to use WindowConstants.listSize/videoSize dynamically
- [x] T021 [US1] Add debounce logic to prevent rapid morph triggers
- [x] T022 [US1] Test morph list→video and video→list animations visually

**Checkpoint**: User Story 1 complete - window morphs smoothly on play/back

---

## Phase 4: User Story 2 - Window Edge Snapping (Priority: P2)

**Goal**: Window snaps to screen edges/corners when dragged near them

**Independent Test**: Drag window near edge → snaps, drag away → detaches, morph while snapped → stays snapped

### Implementation for User Story 2

- [x] T023 [US2] Implement EdgeSnapService class with updateSnapZones() in TubePodPackage/Sources/TubePodFeature/Services/EdgeSnapService.swift
- [x] T024 [US2] Implement detectSnapZone() method to check proximity in EdgeSnapService
- [x] T025 [US2] Implement snapToEdge() method with animation in EdgeSnapService
- [x] T026 [US2] Implement snappedFrame() calculation for all 8 positions in EdgeSnapService
- [x] T027 [US2] Initialize EdgeSnapService in AppDelegate and connect to SnappableWindow
- [x] T028 [US2] Override mouseUp() in SnappableWindow to call detectSnapZone() and snap
- [x] T029 [US2] Add detach() method for when window dragged away from snap
- [x] T030 [US2] Update WindowMorphService to preserve snap position during morph (integrate with EdgeSnapService)
- [x] T031 [US2] Test snapping to all 4 edges and 4 corners
- [x] T032 [US2] Test morph while snapped maintains position

**Checkpoint**: User Story 2 complete - window snaps and morphs preserve snap position

---

## Phase 5: User Story 3 - Minimal Clean Controls (Priority: P3)

**Goal**: Custom Braun-style controls below video, YouTube native controls hidden

**Independent Test**: Play video → no YouTube UI visible, custom controls below video, auto-hide after 2s

### Implementation for User Story 3

- [x] T033 [P] [US3] Create MinimalControlsView with play/pause button in TubePodPackage/Sources/TubePodFeature/Views/Components/MinimalControlsView.swift
- [x] T034 [P] [US3] Add progress/seek bar to MinimalControlsView
- [x] T035 [P] [US3] Add volume slider to MinimalControlsView
- [x] T036 [P] [US3] Add elapsed time / duration display to MinimalControlsView
- [x] T037 [US3] Style MinimalControlsView with Braun aesthetic (minimal, monochrome, clean lines)
- [x] T038 [US3] Update VideoPlayerView to hide YouTube controls (controls: 0, fs: 0, disablekb: 1) in TubePodPackage/Sources/TubePodFeature/Views/VideoPlayerView.swift
- [x] T039 [US3] Update VideoPlayerView layout to position video above controls (not overlay)
- [x] T040 [US3] Integrate MinimalControlsView below video area in VideoPlayerView
- [x] T041 [US3] Connect MinimalControlsView to PlaybackService for state
- [x] T042 [US3] Implement auto-hide logic (2s timeout, reset on hover/interaction)
- [x] T043 [US3] Add smooth fade in/out transitions for controls visibility
- [x] T044 [US3] Verify keyboard shortcuts still work (space, arrows)
- [x] T045 [US3] Test controls appearance and auto-hide behavior

**Checkpoint**: User Story 3 complete - clean controls, no YouTube UI, auto-hide works

---

## Phase 6: User Story 4 - iPod-Style List Hover Highlight (Priority: P4)

**Goal**: List rows show subtle hover highlight distinct from selection

**Independent Test**: Move cursor over list → rows highlight on hover, selection remains distinct

### Implementation for User Story 4

- [x] T046 [US4] Add @State hoveredIndex to iPodVideoList in TubePodPackage/Sources/TubePodFeature/Views/iPodContainerView.swift
- [x] T047 [US4] Add .onHover modifier to iPodCompactRow to track hover state
- [x] T048 [US4] Update iPodCompactRow background logic: selection blue > hover gray > clear
- [x] T049 [US4] Add subtle hover color (5% gray opacity) distinct from selection blue
- [x] T050 [US4] Add smooth fade transition for hover highlight
- [x] T051 [US4] Test hover vs selection visual distinction

**Checkpoint**: User Story 4 complete - hover highlights work, distinct from selection

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Edge cases, refinements, validation

- [x] T052 Handle display configuration change (window repositions to primary display)
- [x] T053 Handle video load failure during morph (show error state)
- [x] T054 Handle rapid video clicks (debounce to most recent selection)
- [x] T055 Verify morph at corner snap expands correctly
- [x] T056 [P] Update CLAUDE.md with new services and models
- [x] T057 Run full quickstart.md validation checklist
- [x] T058 Performance check: verify 60fps animations, <500ms morph, <50ms hover

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3-6)**: All depend on Foundational phase completion
  - US1 (Morphing): Can start after Foundational
  - US2 (Snapping): Can start after Foundational (integrates with US1 for snap-during-morph)
  - US3 (Controls): Can start after Foundational (independent of snapping)
  - US4 (Hover): Can start after Foundational (completely independent)
- **Polish (Phase 7)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational - No dependencies on other stories
- **User Story 2 (P2)**: Integrates with US1 for snap preservation during morph (T030)
- **User Story 3 (P3)**: Independent of US1/US2 - only affects video mode
- **User Story 4 (P4)**: Completely independent - only affects list mode

### Within Each User Story

- Services before view integration
- Core implementation before edge cases
- Visual verification at each checkpoint

### Parallel Opportunities

**Setup Phase (can run in parallel):**
- T002, T003, T004, T005, T006 (all different files/sections)

**User Story 3 (controls - can run in parallel):**
- T033, T034, T035, T036 (different components of MinimalControlsView)

**Across User Stories (if team capacity allows):**
- US3 (Controls) and US4 (Hover) have no dependencies on each other
- US1 and US3 can start simultaneously after Foundational

---

## Parallel Example: User Story 3

```bash
# Launch all control components together:
Task: "Create MinimalControlsView with play/pause button"
Task: "Add progress/seek bar to MinimalControlsView"
Task: "Add volume slider to MinimalControlsView"
Task: "Add elapsed time / duration display to MinimalControlsView"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T006)
2. Complete Phase 2: Foundational (T007-T012)
3. Complete Phase 3: User Story 1 - Morphing (T013-T022)
4. **STOP and VALIDATE**: Test window morphing independently
5. Demo: App morphs from list to video player smoothly

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 (Morphing) → Demo smooth transitions
3. Add User Story 2 (Snapping) → Demo edge snapping + snap-aware morphing
4. Add User Story 3 (Controls) → Demo clean Braun-style controls
5. Add User Story 4 (Hover) → Demo polished list interaction
6. Each story adds value without breaking previous stories

### Recommended Order (Single Developer)

1. **Phase 1**: Setup (all models/enums) - 30 min
2. **Phase 2**: Foundational (window subclass) - 1 hour
3. **Phase 3**: US1 Morphing - 2 hours
4. **Phase 4**: US2 Snapping - 2 hours
5. **Phase 5**: US3 Controls - 2 hours
6. **Phase 6**: US4 Hover - 30 min
7. **Phase 7**: Polish - 1 hour

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Window morphing (US1) is the MVP - delivers core value
- Edge snapping (US2) enhances but isn't required for basic use
- Controls (US3) and Hover (US4) are polish layers
