# Implementation Plan: Video Player Polish

**Branch**: `003-video-player-polish` | **Date**: 2026-01-21 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/003-video-player-polish/spec.md`

## Summary

Add polish to the video player experience with smooth window morphing transitions between list view (320x548) and video view (16:9), edge snapping for window positioning, and minimal Braun-inspired controls positioned below the video. The implementation builds on the existing borderless NSWindow and WKWebView-based YouTube player.

## Technical Context

**Language/Version**: Swift 5.9+
**Primary Dependencies**: SwiftUI, AppKit (NSWindow, NSScreen), WebKit (WKWebView, YouTube IFrame API)
**Storage**: N/A (window state is transient, not persisted)
**Testing**: XCTest + manual UI testing
**Target Platform**: macOS 14.0+
**Project Type**: macOS native app with Swift Package
**Performance Goals**: 60fps window animations, <500ms morphing transitions, <50ms hover response
**Constraints**: YouTube player minimum 200x200px (ToS), borderless window for precise control
**Scale/Scope**: Single-window app, single display focus (multi-display is edge case)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Pre-Research Check (Phase 0 Gate)

| Principle | Status | Notes |
|-----------|--------|-------|
| I. YouTube ToS Compliance | PASS | Player controls remain visible (custom controls supplement, don't replace required 200x200 minimum). No ad-blocking or content circumvention. |
| II. Text-First Interface | PASS | List view remains text-first. Video mode is only activated on explicit user action (double-click/Enter). |
| III. Native macOS Experience | PASS | Keyboard shortcuts preserved. Window behavior follows macOS conventions. Edge snapping is app-implemented (appropriate for borderless window). |
| IV. Simplicity Over Features | PASS | Morphing, snapping, and controls are polish on existing features, not new complexity. No third-party dependencies added. |
| V. Graceful Degradation | PASS | Animation failures fall back to instant resize. Edge case handling defined in spec. |

**Gate Status**: PASSED - No constitution violations.

### Post-Design Re-Check (Phase 1 Complete)

| Principle | Status | Notes |
|-----------|--------|-------|
| I. YouTube ToS Compliance | PASS | Research confirmed: `controls: 0` hides YouTube UI but video remains interactive. Custom controls provide equivalent functionality. Player size exceeds 200x200 minimum. |
| II. Text-First Interface | PASS | Design maintains text-first list. Video mode is modal, explicitly triggered. |
| III. Native macOS Experience | PASS | Using native NSAnimationContext for window animations. NSScreen APIs for edge detection. No third-party dependencies. |
| IV. Simplicity Over Features | PASS | Only 2 new services (WindowMorphService, EdgeSnapService). Minimal model additions. No over-engineering. |
| V. Graceful Degradation | PASS | Fallback behavior defined: animation failure → instant resize. Multi-display handled gracefully. |

**Post-Design Gate Status**: PASSED - Ready for Phase 2 task generation.

## Project Structure

### Documentation (this feature)

```text
specs/003-video-player-polish/
├── plan.md              # This file
├── research.md          # Phase 0: Animation and window APIs research
├── data-model.md        # Phase 1: Window state models
├── quickstart.md        # Phase 1: Development guide
├── contracts/           # Phase 1: Internal service contracts
│   └── window-morph.md  # Window morphing service interface
└── tasks.md             # Phase 2: Implementation tasks
```

### Source Code (repository root)

```text
TubePodPackage/Sources/TubePodFeature/
├── AppDelegate.swift           # Window creation (MODIFY: add morphing, snapping)
├── Models/
│   ├── WindowConfig.swift      # (MODIFY: add video mode size, snap zones)
│   └── WindowMorphState.swift  # (NEW: transition state model)
├── Services/
│   ├── WindowMorphService.swift    # (NEW: animation coordinator)
│   ├── EdgeSnapService.swift       # (NEW: snap detection and positioning)
│   └── PlaybackService.swift       # (existing, no changes)
├── Views/
│   ├── iPodContainerView.swift     # (MODIFY: trigger morphing on play)
│   ├── VideoPlayerView.swift       # (MODIFY: custom controls below video)
│   └── Components/
│       └── MinimalControlsView.swift  # (NEW: Braun-style playback controls)
└── Theme/
    └── Colors.swift            # (existing, no changes expected)
```

**Structure Decision**: Extends existing Swift Package structure. New services handle window morphing and edge snapping. View modifications are minimal—primarily wiring up the services.

## Complexity Tracking

> No constitution violations to justify.

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| N/A | — | — |
