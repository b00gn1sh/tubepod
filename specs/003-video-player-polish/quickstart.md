# Quickstart: Video Player Polish

**Feature**: 003-video-player-polish
**Date**: 2026-01-21

## Prerequisites

- macOS 14.0+ (Sonoma)
- Xcode 15.0+
- Swift 5.9+

## Development Setup

### 1. Clone and checkout feature branch

```bash
git checkout 003-video-player-polish
```

### 2. Open workspace

```bash
open TubePod.xcworkspace
```

### 3. Build and run

- Select `TubePod` scheme
- Build: ⌘B
- Run: ⌘R

## Key Files to Modify

### New Files to Create

| File | Purpose |
|------|---------|
| `Services/WindowMorphService.swift` | Window morphing animation coordinator |
| `Services/EdgeSnapService.swift` | Screen edge detection and snapping |
| `Models/WindowMorphState.swift` | Morph transition state model |
| `Views/Components/MinimalControlsView.swift` | Braun-style playback controls |

### Existing Files to Modify

| File | Changes |
|------|---------|
| `AppDelegate.swift` | Add morph/snap service integration, create SnappableWindow subclass |
| `Models/WindowConfig.swift` | Add video mode size constants |
| `Views/iPodContainerView.swift` | Trigger morphing on play, add hover state to list rows |
| `Views/VideoPlayerView.swift` | Replace overlay controls with below-video controls, hide YouTube UI |

## Implementation Order

### Phase 1: Window Morphing (P1 - Core)

1. Create `WindowMorphState` model
2. Update `WindowConfig` with video mode size
3. Create `WindowMorphService`
4. Modify `AppDelegate` to use custom window class
5. Connect morph trigger from `iPodContainerView`
6. Test: Double-click video → window morphs to 16:9

### Phase 2: Edge Snapping (P2)

1. Create `EdgeSnapService`
2. Implement snap zone detection
3. Add visual feedback during drag (optional)
4. Integrate with morph service (preserve snap during morph)
5. Test: Drag window to edge → snaps, morph → stays snapped

### Phase 3: Minimal Controls (P3)

1. Create `MinimalControlsView`
2. Update `VideoPlayerView` to position controls below video
3. Modify YouTube embed parameters to hide native controls
4. Implement auto-hide with 2s timeout
5. Test: Play video → clean controls below, auto-hide after inactivity

### Phase 4: List Hover (P4)

1. Add `@State hoveredIndex` to list view
2. Implement `.onHover` on rows
3. Add subtle hover highlight (distinct from selection)
4. Test: Hover over rows → subtle highlight appears

## Testing Checklist

### Window Morphing
- [ ] Double-click video morphs window to 16:9
- [ ] Back button morphs back to list size
- [ ] Morphing completes in <500ms
- [ ] No visual glitches during animation
- [ ] Rapid clicking is debounced

### Edge Snapping
- [ ] Window snaps to all 4 edges
- [ ] Window snaps to all 4 corners
- [ ] Snap zone is ~20px from edge
- [ ] Can drag away to detach
- [ ] Morph preserves snap position

### Controls
- [ ] YouTube native controls hidden
- [ ] Custom controls visible below video
- [ ] Play/pause button works
- [ ] Progress bar shows/seeks correctly
- [ ] Volume slider works
- [ ] Controls auto-hide after 2s
- [ ] Hovering prevents auto-hide
- [ ] Keyboard shortcuts work (space, arrows)

### List Hover
- [ ] Hover shows subtle highlight
- [ ] Hover distinct from selection blue
- [ ] Hover fades out on mouse leave
- [ ] Selection takes precedence over hover

## Common Issues

### Window doesn't morph
- Check `WindowMorphService` is initialized in `AppDelegate`
- Verify morph trigger is connected in `iPodContainerView`
- Check console for animation errors

### Snap not working
- Verify `NSScreen.main?.visibleFrame` returns valid frame
- Check snap zone calculations
- Test with different dock positions (left, bottom, right)

### YouTube controls still visible
- Verify `controls: 0` in playerVars
- Check that custom HTML is being loaded (not URL navigation)
- Clear WKWebView cache if needed

### Auto-hide not working
- Check timer is being created and not cancelled prematurely
- Verify `isHovering` state is being tracked correctly
- Test with console logging for state changes

## Debug Tips

```swift
// Enable WKWebView inspector (already in VideoPlayerView)
#if DEBUG
if #available(macOS 13.3, *) {
    webView.isInspectable = true
}
#endif

// Log morph state changes
morphService.statePublisher.sink { state in
    print("Morph state: \(state)")
}

// Log snap events
snapService.snapEdgePublisher.sink { edge in
    print("Snapped to: \(edge)")
}
```

## Resources

- [NSAnimationContext Documentation](https://developer.apple.com/documentation/appkit/nsanimationcontext)
- [NSWindow setFrame:display:animate:](https://developer.apple.com/documentation/appkit/nswindow/1419753-setframe)
- [YouTube IFrame API Player Parameters](https://developers.google.com/youtube/player_parameters)
- [spec.md](./spec.md) - Feature specification
- [data-model.md](./data-model.md) - Data model definitions
- [contracts/window-services.md](./contracts/window-services.md) - Service interfaces
