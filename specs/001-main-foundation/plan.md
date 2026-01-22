# Implementation Plan: TubePod Main Foundation

**Branch**: `001-main-foundation` | **Date**: 2026-01-21 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-main-foundation/spec.md`

## Summary

Build a native macOS application that wraps YouTube in a WKWebView with CSS injection to create a text-first, iPod-inspired browsing experience. The app hides thumbnails by default (revealing on hover), strips Shorts/recommendations/comments, provides keyboard navigation, and includes a floating mini-player window—all while remaining YouTube ToS compliant.

## Technical Context

**Language/Version**: Swift 5.9+, SwiftUI
**Primary Dependencies**: WebKit (WKWebView, WKUserContentController), AppKit (NSWindow management)
**Storage**: UserDefaults (window positions, appearance preference), WKWebView cookies (YouTube session)
**Testing**: XCTest for unit tests, XCUITest for UI automation
**Target Platform**: macOS 13.0 (Ventura) and later
**Project Type**: Single macOS application
**Performance Goals**: 3s app launch, 5s YouTube load, 100ms keyboard response, 60fps scrolling
**Constraints**: Minimum 200x200px player size (YouTube ToS), App Sandbox with outgoing network only
**Scale/Scope**: Single-user desktop app, ~15 source files, 2 windows (main + mini-player)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Evidence |
|-----------|--------|----------|
| **I. YouTube ToS Compliance** | ✅ PASS | FR-001 loads youtube.com directly; FR-016 enforces 200×200px minimum; no downloading/caching; Premium ads handled by YouTube |
| **II. Text-First Interface** | ✅ PASS | FR-002 hides thumbnails by default; FR-003 reveals one thumbnail on hover; FR-017 specifies iPod styling with blue selection highlight |
| **III. Native macOS Experience** | ✅ PASS | FR-011/FR-012 provide keyboard shortcuts; FR-013/FR-014/FR-015 implement proper window management; SC-009 requires 3s launch |
| **IV. Simplicity Over Features** | ✅ PASS | Using WKWebView (built-in), CSS injection (no JS frameworks), UserDefaults (built-in); V2 features (Now Playing, Menu Bar, PiP) explicitly excluded |
| **V. Graceful Degradation** | ✅ PASS | Edge cases specify graceful handling of DOM changes, network loss, auth failures; semantic CSS selectors preferred |

**Gate Status**: PASSED — All 5 principles satisfied. Proceeding to Phase 0.

## Project Structure

### Documentation (this feature)

```text
specs/001-main-foundation/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (JS bridge interface)
└── tasks.md             # Phase 2 output (/speckit.tasks command)
```

### Source Code (repository root)

```text
TubePod/
├── TubePodApp.swift              # @main entry point, Scene definitions
├── AppDelegate.swift             # AppKit bridge for window management
├── AppState.swift                # Observable app state (playback, navigation)
├── Views/
│   ├── MainContentView.swift     # Primary browser view container
│   ├── MiniPlayerView.swift      # Floating player view
│   └── PreferencesView.swift     # Settings (appearance toggle)
├── WebView/
│   ├── YouTubeWebView.swift      # NSViewRepresentable WKWebView wrapper
│   ├── WebViewCoordinator.swift  # WKNavigationDelegate, WKScriptMessageHandler
│   ├── CSSInjector.swift         # CSS generation for light/dark modes
│   └── JSBridge.swift            # JavaScript helpers for playback control
├── Services/
│   ├── WindowManager.swift       # Window positioning, floating behavior
│   ├── KeyboardManager.swift     # Global keyboard shortcut handling
│   └── PreferencesManager.swift  # UserDefaults wrapper
├── Resources/
│   ├── Assets.xcassets           # App icon, colors
│   └── Styles/
│       ├── light-mode.css        # iPod light theme CSS
│       └── dark-mode.css         # Dark theme CSS
└── Info.plist                    # App configuration, WKAppBoundDomains

TubePodTests/
├── CSSInjectorTests.swift        # CSS generation unit tests
├── JSBridgeTests.swift           # JS message parsing tests
└── PreferencesManagerTests.swift # UserDefaults persistence tests

TubePodUITests/
├── LaunchTests.swift             # App launch and YouTube load tests
└── NavigationTests.swift         # Keyboard shortcut tests
```

**Structure Decision**: Single macOS application project with standard Xcode layout. CSS files stored as resources for easy iteration. Tests separated into unit (TubePodTests) and UI (TubePodUITests) targets.

## Complexity Tracking

> No constitution violations requiring justification.

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| N/A | — | — |
