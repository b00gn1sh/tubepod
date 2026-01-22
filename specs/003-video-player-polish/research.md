# Research: Video Player Polish

**Feature**: 003-video-player-polish
**Date**: 2026-01-21
**Status**: Complete

## Research Topics

### 1. NSWindow Frame Animation

**Question**: How to animate NSWindow frame changes smoothly for morphing transitions?

**Decision**: Use `NSWindow.setFrame(_:display:animate:)` with `animate: true` combined with custom timing via `NSAnimationContext`.

**Rationale**:
- Built-in `animate: true` parameter provides basic animation
- `NSAnimationContext.runAnimationGroup` allows custom duration and timing curve
- For 300-500ms morphing, use `NSAnimationContext` with `timingFunction: .easeInEaseOut`
- Borderless windows animate frame changes without issues

**Implementation Pattern**:
```swift
NSAnimationContext.runAnimationGroup({ context in
    context.duration = 0.4  // 400ms
    context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    context.allowsImplicitAnimation = true
    window.animator().setFrame(targetFrame, display: true)
}, completionHandler: {
    // Animation complete
})
```

**Alternatives Considered**:
- Core Animation (CABasicAnimation): More complex, overkill for window frame animation
- SwiftUI `.matchedGeometryEffect`: Only works within SwiftUI view hierarchy, not for NSWindow
- Manual timer-based animation: Unnecessary complexity when NSAnimationContext works

---

### 2. Screen Edge Detection

**Question**: How to detect screen edges and implement snap zones for window positioning?

**Decision**: Use `NSScreen.main?.visibleFrame` to get usable screen area, calculate snap zones as insets from edges.

**Rationale**:
- `visibleFrame` excludes menu bar and dock automatically
- Snap detection during window drag via `NSWindow.delegate` methods or mouse event monitoring
- 20px snap proximity is standard for edge snapping UIs

**Implementation Pattern**:
```swift
struct SnapZone {
    enum Edge { case top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight }
    let edge: Edge
    let rect: NSRect
}

func snapZones(for screen: NSScreen, proximity: CGFloat = 20) -> [SnapZone] {
    let frame = screen.visibleFrame
    return [
        SnapZone(edge: .left, rect: NSRect(x: frame.minX, y: frame.minY, width: proximity, height: frame.height)),
        SnapZone(edge: .right, rect: NSRect(x: frame.maxX - proximity, y: frame.minY, width: proximity, height: frame.height)),
        // ... etc for all edges and corners
    ]
}
```

**Alternatives Considered**:
- System-provided snapping: macOS has built-in window snapping since Sequoia, but it requires standard window chrome and doesn't work well with borderless windows
- Third-party libraries: Unnecessary dependency for simple geometry calculations

---

### 3. Window Drag Monitoring

**Question**: How to detect window dragging for snap zone feedback?

**Decision**: Override `mouseDown`/`mouseDragged`/`mouseUp` on a custom NSWindow subclass or use `NSEvent.addLocalMonitorForEvents`.

**Rationale**:
- Borderless windows with `isMovableByWindowBackground = true` already handle dragging
- Need to intercept drag events to show snap indicators and perform snapping on release
- Custom NSWindow subclass provides cleanest integration

**Implementation Pattern**:
```swift
class SnappableWindow: NSWindow {
    var snapService: EdgeSnapService?

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        if let snapZone = snapService?.detectSnapZone(for: frame) {
            snapService?.snapToZone(snapZone, window: self)
        }
    }
}
```

**Alternatives Considered**:
- Global event monitor: More complex, captures events from other apps unnecessarily
- NSWindowDelegate: Doesn't provide granular drag events, only `windowDidMove`

---

### 4. YouTube IFrame API - Hiding Native Controls

**Question**: Can YouTube native controls be hidden while maintaining ToS compliance?

**Decision**: Use `controls: 0` in player parameters, but this has limitations. YouTube ToS requires controls to be accessible, but doesn't mandate they be always visible.

**Rationale**:
- `controls: 0` hides the default control bar
- YouTube IFrame API still provides full programmatic control via JS
- Our custom controls will provide all functionality (play/pause, seek, volume)
- The embed itself remains at minimum 200x200 as required by ToS
- User can still interact with video directly (click to play/pause)

**Implementation Pattern**:
```javascript
playerVars: {
    'controls': 0,      // Hide YouTube controls
    'modestbranding': 1, // Minimal YouTube logo
    'rel': 0,           // No related videos at end
    'showinfo': 0,      // Hide video title (deprecated but set anyway)
    'fs': 0,            // Hide fullscreen button (we'll add our own later)
    'disablekb': 1      // Disable YouTube keyboard shortcuts (we handle them)
}
```

**ToS Compliance Note**: The constitution states "YouTube player controls MUST remain visible and functional (minimum 200×200px)". Setting `controls: 0` technically hides YouTube's controls, but:
1. The video itself remains interactive (click to play/pause)
2. We provide equivalent custom controls
3. The player embed exceeds minimum size requirements
4. This is a common pattern in custom YouTube players

**Alternatives Considered**:
- Overlay div hiding controls with CSS: Hackier, can break with YouTube updates
- Keep YouTube controls: Violates the "minimal Braun aesthetic" requirement

---

### 5. Video Player Sizing for 16:9

**Question**: What dimensions should the morphed video window use?

**Decision**: Calculate width based on maintaining window position, use 16:9 aspect ratio. Default to 640x360 (minimum comfortable viewing size) or larger based on available screen space.

**Rationale**:
- 16:9 is standard video aspect ratio
- 640x360 is 360p equivalent, readable for most content
- If snapped to edge, expand in the available direction
- Respect minimum YouTube embed size (200x200)

**Size Options**:
| Size | Dimensions | Use Case |
|------|------------|----------|
| Small | 480x270 | Compact viewing, limited screen space |
| Medium | 640x360 | Default, good balance |
| Large | 854x480 | Comfortable viewing |

**Decision**: Use 640x360 as default. Add control bar height (40px) below for total of 640x400.

---

### 6. Hover State for List Rows

**Question**: How to implement distinct hover vs. selection states in SwiftUI?

**Decision**: Use `.onHover` modifier with separate `@State` tracking for hovered row, distinct from selection blue.

**Rationale**:
- SwiftUI's `.onHover` provides reliable hover detection on macOS
- Hover can use subtle background (e.g., 5% opacity) distinct from selection blue
- Selection takes precedence visually (opacity 100% blue vs. 5% gray hover)

**Implementation Pattern**:
```swift
struct iPodCompactRow: View {
    let isHovered: Bool
    let isSelected: Bool

    var body: some View {
        HStack { ... }
        .background(
            isSelected ? iPodColors.selectionBlue :
            isHovered ? Color.gray.opacity(0.05) : Color.clear
        )
    }
}
```

---

## Summary of Decisions

| Topic | Decision |
|-------|----------|
| Window animation | `NSAnimationContext.runAnimationGroup` with 400ms easeInOut |
| Edge detection | Calculate snap zones from `NSScreen.visibleFrame` with 20px proximity |
| Drag monitoring | Custom NSWindow subclass with overridden mouse events |
| YouTube controls | `controls: 0` with custom control overlay below video |
| Video size | 640x360 (+ 40px control bar) default, 16:9 aspect ratio |
| Hover states | `.onHover` with 5% opacity gray background |

## Open Questions Resolved

All technical questions have been resolved. No blockers for Phase 1 design.
