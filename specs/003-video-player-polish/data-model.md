# Data Model: Video Player Polish

**Feature**: 003-video-player-polish
**Date**: 2026-01-21

## Entities

### WindowMode

Represents the current display mode of the main window.

```swift
enum WindowMode: Equatable, Sendable {
    case list       // 320x548 iPod list view
    case video      // 640x400 video player view (16:9 + controls)
}
```

**Transitions**:
- `list` → `video`: Triggered by video play action (double-click, Enter, play button)
- `video` → `list`: Triggered by back button or video end

---

### SnapEdge

Represents the screen edge or corner where the window is snapped.

```swift
enum SnapEdge: Equatable, Sendable {
    case none           // Free floating
    case top
    case bottom
    case left
    case right
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}
```

**Relationships**:
- Window can be snapped to exactly one edge/corner or none
- Snap position influences morph expansion direction

---

### WindowMorphState

Tracks the current state of a morphing transition.

```swift
struct WindowMorphState: Equatable, Sendable {
    /// Whether a morph animation is currently in progress
    var isAnimating: Bool

    /// Source window frame (before morph)
    var sourceFrame: CGRect

    /// Target window frame (after morph)
    var targetFrame: CGRect

    /// Current mode being transitioned to
    var targetMode: WindowMode

    /// Animation progress (0.0 to 1.0)
    var progress: CGFloat

    static let idle = WindowMorphState(
        isAnimating: false,
        sourceFrame: .zero,
        targetFrame: .zero,
        targetMode: .list,
        progress: 0
    )
}
```

**State Transitions**:
```
idle (isAnimating: false)
    ↓ startMorph(to: .video)
animating (isAnimating: true, progress: 0→1)
    ↓ animationComplete()
idle (isAnimating: false)
```

---

### SnapZone

Represents a region near a screen edge that triggers snapping.

```swift
struct SnapZone: Equatable, Sendable {
    /// Which edge this zone represents
    let edge: SnapEdge

    /// The rectangular region that triggers snapping
    let rect: CGRect

    /// Whether the window is currently within this zone
    var isActive: Bool
}
```

**Invariants**:
- `rect` is always within `NSScreen.visibleFrame` bounds
- Zone width/height is fixed at 20 pixels (snap proximity)

---

### ControlsState

Tracks the visibility and interaction state of custom video controls.

```swift
struct ControlsState: Equatable, Sendable {
    /// Whether controls are currently visible
    var isVisible: Bool

    /// Timestamp when controls were last shown (for auto-hide)
    var lastShownAt: Date?

    /// Whether mouse is hovering over controls area
    var isHovering: Bool

    /// Auto-hide delay in seconds
    static let autoHideDelay: TimeInterval = 2.0
}
```

**State Transitions**:
```
hidden (isVisible: false)
    ↓ mouseEnter / keyPress / tap
visible (isVisible: true, lastShownAt: now)
    ↓ mouseLeave + 2s timeout
hidden (isVisible: false)
```

---

### HoverState (for list rows)

Tracks which list row is being hovered.

```swift
struct ListHoverState: Equatable, Sendable {
    /// Index of the currently hovered row, or nil if none
    var hoveredIndex: Int?

    /// Whether hover effects should be shown (disabled during scrolling)
    var isEnabled: Bool
}
```

---

## Relationships Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                        AppDelegate                           │
│  ┌─────────────┐  ┌──────────────┐  ┌─────────────────────┐ │
│  │ WindowMode  │  │ SnapEdge     │  │ WindowMorphState    │ │
│  │ .list       │  │ .bottomRight │  │ isAnimating: false  │ │
│  │ .video      │  │ .none        │  │ progress: 0.0       │ │
│  └─────────────┘  └──────────────┘  └─────────────────────┘ │
│         │                │                    │              │
│         └────────────────┼────────────────────┘              │
│                          │                                   │
│                          ▼                                   │
│              ┌──────────────────────┐                        │
│              │  WindowMorphService  │                        │
│              │  - morphToVideo()    │                        │
│              │  - morphToList()     │                        │
│              │  - calculateFrame()  │                        │
│              └──────────────────────┘                        │
│                          │                                   │
│         ┌────────────────┼────────────────┐                  │
│         ▼                ▼                ▼                  │
│  ┌────────────┐  ┌─────────────┐  ┌──────────────────┐      │
│  │ SnapZone[] │  │ ControlsState│  │ ListHoverState  │      │
│  │ (computed) │  │ (video mode) │  │ (list mode)     │      │
│  └────────────┘  └─────────────┘  └──────────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

## Validation Rules

### WindowMode
- Only one mode active at a time
- Transitions must complete before another can start

### SnapEdge
- Must correspond to valid screen edge
- Corner snaps take precedence over edge snaps when near corners

### WindowMorphState
- `progress` must be in range [0.0, 1.0]
- `sourceFrame` and `targetFrame` must be valid CGRects (positive dimensions)
- `isAnimating` must be true while `progress` is changing

### ControlsState
- `lastShownAt` must be non-nil when `isVisible` is true
- Auto-hide timer resets on any user interaction

## Constants

```swift
struct WindowConstants {
    /// List mode dimensions (iPod classic)
    static let listSize = CGSize(width: 320, height: 548)

    /// Video mode dimensions (16:9 + control bar)
    static let videoSize = CGSize(width: 640, height: 400)

    /// Video area only (16:9)
    static let videoAreaSize = CGSize(width: 640, height: 360)

    /// Control bar height
    static let controlBarHeight: CGFloat = 40

    /// Morph animation duration
    static let morphDuration: TimeInterval = 0.4

    /// Snap zone proximity in pixels
    static let snapProximity: CGFloat = 20

    /// Controls auto-hide delay
    static let controlsAutoHide: TimeInterval = 2.0
}
```
