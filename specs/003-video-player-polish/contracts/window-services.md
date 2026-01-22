# Window Services Contract

**Feature**: 003-video-player-polish
**Date**: 2026-01-21

## WindowMorphService

Coordinates window morphing transitions between list and video modes.

### Interface

```swift
@MainActor
protocol WindowMorphServiceProtocol {
    /// Current morph state
    var state: WindowMorphState { get }

    /// Publisher for state changes
    var statePublisher: AnyPublisher<WindowMorphState, Never> { get }

    /// Morph from current mode to video player mode
    /// - Parameters:
    ///   - window: The NSWindow to animate
    ///   - snapEdge: Current snap position (affects expansion direction)
    ///   - completion: Called when animation completes
    func morphToVideo(
        window: NSWindow,
        snapEdge: SnapEdge,
        completion: (() -> Void)?
    )

    /// Morph from video mode back to list mode
    /// - Parameters:
    ///   - window: The NSWindow to animate
    ///   - snapEdge: Current snap position (affects contraction direction)
    ///   - completion: Called when animation completes
    func morphToList(
        window: NSWindow,
        snapEdge: SnapEdge,
        completion: (() -> Void)?
    )

    /// Cancel any in-progress morph animation
    func cancelMorph()
}
```

### Behavior Specification

**morphToVideo**:
1. If `state.isAnimating`, ignore call (debounce)
2. Calculate target frame based on:
   - If `snapEdge == .none`: Expand from center
   - If `snapEdge == .left`: Expand rightward, keep left edge fixed
   - If `snapEdge == .right`: Expand leftward, keep right edge fixed
   - Corner snaps: Expand away from corner
3. Set `state.isAnimating = true`
4. Animate window frame over 400ms with easeInOut timing
5. On complete: Set `state.isAnimating = false`, call completion

**morphToList**:
1. Same logic as morphToVideo but reverse (contract instead of expand)
2. Return to original list position if remembered, otherwise center

**cancelMorph**:
1. Stop any running animation immediately
2. Snap to nearest complete state (either list or video size)
3. Set `state.isAnimating = false`

---

## EdgeSnapService

Detects screen edges and handles window snapping.

### Interface

```swift
@MainActor
protocol EdgeSnapServiceProtocol {
    /// Current snap state
    var currentSnapEdge: SnapEdge { get }

    /// All snap zones for the current screen
    var snapZones: [SnapZone] { get }

    /// Publisher for snap edge changes
    var snapEdgePublisher: AnyPublisher<SnapEdge, Never> { get }

    /// Calculate snap zones for the given screen
    /// - Parameter screen: The NSScreen to calculate zones for
    func updateSnapZones(for screen: NSScreen)

    /// Detect if window position is within a snap zone
    /// - Parameter windowFrame: Current window frame
    /// - Returns: The snap zone if within proximity, nil otherwise
    func detectSnapZone(for windowFrame: CGRect) -> SnapZone?

    /// Snap window to the given edge
    /// - Parameters:
    ///   - edge: Edge to snap to
    ///   - window: Window to reposition
    ///   - windowMode: Current window mode (affects snapped size)
    func snapToEdge(
        _ edge: SnapEdge,
        window: NSWindow,
        windowMode: WindowMode
    )

    /// Detach window from current snap
    func detach()

    /// Calculate snapped frame for a given edge and window mode
    /// - Parameters:
    ///   - edge: Target snap edge
    ///   - screen: Screen to snap to
    ///   - windowMode: Window mode (list or video)
    /// - Returns: The frame the window should have when snapped
    func snappedFrame(
        for edge: SnapEdge,
        on screen: NSScreen,
        windowMode: WindowMode
    ) -> CGRect
}
```

### Behavior Specification

**updateSnapZones**:
1. Get `screen.visibleFrame` (excludes menu bar, dock)
2. Create 8 snap zones (4 edges + 4 corners)
3. Each zone is `snapProximity` (20px) wide/tall inset from edge

**detectSnapZone**:
1. Check if window center or edges intersect any snap zone rect
2. Corner zones take precedence (check first)
3. Return first matching zone, or nil

**snapToEdge**:
1. Calculate target position flush with edge
2. For corners, align to both edges
3. Animate window position (fast, ~100ms)
4. Update `currentSnapEdge`

**snappedFrame** calculation rules:
| Edge | Horizontal Position | Vertical Position |
|------|--------------------|--------------------|
| top | Centered | Flush to top of visibleFrame |
| bottom | Centered | Flush to bottom of visibleFrame |
| left | Flush to left | Vertically centered |
| right | Flush to right | Vertically centered |
| topLeft | Flush to left | Flush to top |
| topRight | Flush to right | Flush to top |
| bottomLeft | Flush to left | Flush to bottom |
| bottomRight | Flush to right | Flush to bottom |

---

## PlaybackControlsService

Manages visibility and state of custom video controls.

### Interface

```swift
@MainActor
protocol PlaybackControlsServiceProtocol {
    /// Current controls visibility state
    var controlsState: ControlsState { get }

    /// Publisher for controls state changes
    var controlsStatePublisher: AnyPublisher<ControlsState, Never> { get }

    /// Show controls and reset auto-hide timer
    func showControls()

    /// Hide controls immediately
    func hideControls()

    /// Called when mouse enters controls area
    func mouseEntered()

    /// Called when mouse exits controls area
    func mouseExited()

    /// Reset auto-hide timer (call on any user interaction)
    func resetAutoHideTimer()
}
```

### Behavior Specification

**showControls**:
1. Set `controlsState.isVisible = true`
2. Set `controlsState.lastShownAt = Date()`
3. Start auto-hide timer

**hideControls**:
1. Cancel any pending auto-hide timer
2. Set `controlsState.isVisible = false`

**Auto-hide logic**:
1. Timer starts when controls become visible
2. Timer resets on: mouse movement, key press, mouse enter
3. Timer fires after 2 seconds of inactivity
4. If `controlsState.isHovering == true`, don't hide (wait for mouse exit)

---

## Integration Points

### AppDelegate → Services

```swift
// In AppDelegate
let morphService = WindowMorphService()
let snapService = EdgeSnapService()

// On video play:
morphService.morphToVideo(window: window, snapEdge: snapService.currentSnapEdge) {
    // Update view state
}

// On window drag end:
if let zone = snapService.detectSnapZone(for: window.frame) {
    snapService.snapToEdge(zone.edge, window: window, windowMode: currentMode)
}
```

### Views → Services

```swift
// In iPodContainerView - trigger morph on play
.onReceive(playTrigger) { video in
    AppDelegate.shared.morphService.morphToVideo(...)
}

// In VideoPlayerView - control visibility
.onHover { hovering in
    if hovering { controlsService.mouseEntered() }
    else { controlsService.mouseExited() }
}
```
