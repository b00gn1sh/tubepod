# Feature Specification: Video Player Polish

**Feature Branch**: `003-video-player-polish`
**Created**: 2026-01-21
**Status**: Draft
**Input**: User description: "Add polish to video player with morphing window transitions, edge snapping, and minimal Braun-inspired controls"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Morphing Window Transition (Priority: P1)

When a user selects a video from the iPod list view, the compact 320x548 window smoothly morphs into a 16:9 video player. The transition should feel fluid and intentional, reflecting Braun/Dieter Rams design principles of simplicity and purposeful motion.

**Why this priority**: This is the core interaction that transforms the browsing experience into the viewing experience. Without this, the app feels disjointed.

**Independent Test**: Can be fully tested by double-clicking any video in the list and observing the window transformation. Delivers an elegant, cohesive experience.

**Acceptance Scenarios**:

1. **Given** user is viewing the video list, **When** user double-clicks a video, **Then** the window smoothly morphs from 320x548 to a 16:9 aspect ratio over 300-500ms
2. **Given** video is playing in 16:9 mode, **When** user clicks the back button, **Then** the window smoothly morphs back to the 320x548 list view
3. **Given** transition is in progress, **When** user attempts another action, **Then** the current transition completes before responding

---

### User Story 2 - Window Edge Snapping (Priority: P2)

The window can snap to any edge of the user's display (top, bottom, left, right, corners) or float freely anywhere on screen. This allows users to position the player exactly where they want while multitasking.

**Why this priority**: Edge snapping enhances the utility of a compact player, making it easy to position while working on other tasks.

**Independent Test**: Can be tested by dragging the window near screen edges and observing snap behavior. Delivers convenient window positioning.

**Acceptance Scenarios**:

1. **Given** user is dragging the window, **When** the window approaches within 20 pixels of a screen edge, **Then** a visual indicator shows the snap zone
2. **Given** user releases the window within a snap zone, **Then** the window snaps flush to that edge
3. **Given** window is snapped to an edge, **When** user drags it away, **Then** the window detaches and can float freely
4. **Given** window is snapped to an edge, **When** user triggers the morphing transition, **Then** the window expands/contracts while maintaining its snapped position

---

### User Story 3 - Minimal Clean Controls (Priority: P3)

Video playback controls are minimal, clean, and positioned outside the video viewing area. YouTube's native controls are hidden, replaced with custom controls that match the Braun/iPod aesthetic.

**Why this priority**: The visual design reinforces the product identity. Clean controls complete the premium, focused experience.

**Independent Test**: Can be tested by playing a video and interacting with playback controls. Delivers a distraction-free, cohesive viewing experience.

**Acceptance Scenarios**:

1. **Given** video is playing, **When** user views the player, **Then** no YouTube branding or native controls are visible
2. **Given** video is playing, **When** user hovers over the video area, **Then** minimal custom controls fade in below the video
3. **Given** controls are visible, **When** user moves mouse away, **Then** controls fade out after 2 seconds
4. **Given** user wants to pause, **When** user presses spacebar or clicks pause button, **Then** playback pauses immediately
5. **Given** user wants to adjust volume, **When** user uses volume slider or keyboard shortcuts, **Then** volume changes smoothly

---

### User Story 4 - iPod-Style List Hover Highlight (Priority: P4)

As user moves their cursor over items in the video list, each row highlights with the classic iPod blue selection style, providing clear visual feedback.

**Why this priority**: Enhances the tactile feel of the interface, reinforcing the iPod aesthetic even before selection.

**Independent Test**: Can be tested by moving cursor over list items and observing highlight behavior.

**Acceptance Scenarios**:

1. **Given** user is viewing the list, **When** cursor enters a row, **Then** that row shows a subtle highlight effect
2. **Given** a row is highlighted on hover, **When** cursor leaves the row, **Then** highlight smoothly fades out
3. **Given** a row is both hovered and selected, **Then** the selected state takes visual precedence

---

### Edge Cases

- What happens when window is snapped and user changes display configuration (e.g., disconnects monitor)?
  - Window repositions to primary display, maintaining relative position if possible
- What happens if video fails to load during morphing transition?
  - Transition completes, then error state displays in the video area with option to retry or go back
- What happens when user rapidly clicks multiple videos?
  - System queues only the most recent selection, ignoring intermediate clicks
- What happens if window is morphed while snapped at screen corner?
  - Window expands from the corner, staying snapped to that corner position

## Requirements *(mandatory)*

### Functional Requirements

**Window Morphing**
- **FR-001**: System MUST animate window size changes from list view (320x548) to video view (16:9 aspect ratio) smoothly
- **FR-002**: System MUST complete morphing transitions within 300-500 milliseconds
- **FR-003**: System MUST support bi-directional morphing (list-to-video and video-to-list)
- **FR-004**: System MUST maintain window position anchor point during morphing (expands from current location)

**Edge Snapping**
- **FR-005**: System MUST detect when window is within snap proximity (20 pixels) of any screen edge
- **FR-006**: System MUST provide visual feedback when window enters a snap zone
- **FR-007**: System MUST snap window flush to screen edge when released in snap zone
- **FR-008**: System MUST allow window to detach from snapped position when dragged away
- **FR-009**: System MUST preserve snap position during morphing transitions

**Video Controls**
- **FR-010**: System MUST hide all YouTube native controls and branding
- **FR-011**: System MUST provide custom play/pause control
- **FR-012**: System MUST provide custom volume control with slider
- **FR-013**: System MUST provide custom progress/seek bar
- **FR-014**: System MUST provide elapsed time and total duration display
- **FR-015**: Controls MUST appear below the video viewing area (not overlaid)
- **FR-016**: Controls MUST auto-hide after 2 seconds of mouse inactivity
- **FR-017**: Controls MUST respond to keyboard shortcuts (space=play/pause, arrows=seek/volume)

**List Interaction**
- **FR-018**: System MUST highlight list rows on mouse hover
- **FR-019**: Hover highlight MUST be visually distinct from selection highlight

### Key Entities

- **WindowState**: Current window mode (list or video), position, snap status, dimensions
- **SnapZone**: Screen edge or corner where window can attach, with visual indicator state
- **PlaybackControls**: Visibility state, current values (volume, progress, play state)
- **TransitionState**: Current animation progress, source dimensions, target dimensions

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Window morphing animation completes within 500ms with no visible stuttering or frame drops
- **SC-002**: Users can snap the window to any screen edge within 2 attempts
- **SC-003**: Custom controls provide all essential playback functions (play/pause, seek, volume) accessible within 1 click
- **SC-004**: No YouTube branding or native UI elements are visible during playback
- **SC-005**: 90% of test users describe the interface as "clean" or "minimal" in usability testing
- **SC-006**: Hover highlights respond within 50ms of cursor entering a row
- **SC-007**: Control auto-hide behavior feels natural (not too fast, not too slow) to 80% of test users

## Assumptions

- The existing borderless window implementation provides the foundation for custom window management
- YouTube IFrame API allows hiding native controls via parameters
- macOS window APIs support smooth frame animations
- Edge snapping is implemented at the application level (not relying on macOS native snapping)
- Video aspect ratio is always 16:9; letterboxing handles non-standard content
- Minimum video player size respects YouTube ToS (200x150 minimum)

## Out of Scope

- Picture-in-picture mode (separate feature)
- Multiple simultaneous video windows
- Full-screen mode (may be added later)
- Airplay/casting functionality
- Subtitle/caption controls (future enhancement)
- Playback speed controls (future enhancement)
