<!--
Sync Impact Report
==================
Version change: 0.0.0 → 1.0.0 (MAJOR - initial constitution)
Modified principles: N/A (new)
Added sections: Core Principles (5), Technical Constraints, Development Workflow, Governance
Removed sections: None (replaced template placeholders)
Templates requiring updates:
  - .specify/templates/plan-template.md: ✅ Compatible (has Constitution Check section)
  - .specify/templates/spec-template.md: ✅ Compatible (no constitution-specific requirements)
  - .specify/templates/tasks-template.md: ✅ Compatible (follows phase-based structure)
Follow-up TODOs: None
-->

# TubePod Constitution

## Core Principles

### I. YouTube ToS Compliance (NON-NEGOTIABLE)

TubePod MUST remain fully compliant with YouTube's Terms of Service and API policies at all times. This is the foundational constraint that shapes all technical decisions.

**Requirements:**
- All video playback MUST occur through official YouTube embeds or the youtube.com website
- The app MUST NOT download, cache, or store video content locally
- The app MUST NOT programmatically block, skip, or circumvent advertisements
- YouTube player controls MUST remain visible and functional (minimum 200×200px)
- The app MUST NOT circumvent age restrictions, regional blocks, or content gates
- User authentication MUST use standard OAuth flows through YouTube's official login

**Rationale:** Non-compliance risks legal action and undermines the project's legitimacy as a "clean" YouTube experience.

### II. Text-First Interface

The interface MUST prioritize text over visual media, following the iPod Video (5th generation) design philosophy: every pixel earns its place.

**Requirements:**
- Video listings MUST display as text-based lists by default (title, channel, duration, metadata)
- Thumbnails MUST be hidden by default and revealed only on hover or explicit selection
- Only one thumbnail may be visible at any time
- No decorative gradients, shadows, or chrome—pure information hierarchy
- Selection state MUST be unmistakably obvious (full-width blue highlight bar)

**Rationale:** This principle defines TubePod's core differentiation—a distraction-free, focused viewing experience that reduces visual noise.

### III. Native macOS Experience

TubePod MUST feel like a first-class macOS citizen, not a web app wrapper.

**Requirements:**
- All common actions MUST have keyboard shortcuts
- Window behavior MUST follow macOS conventions (resizing, positioning, fullscreen)
- The app MUST integrate with system features where appropriate (menu bar, Now Playing)
- The app MUST respect system appearance settings when user enables appearance toggle
- Performance MUST meet native app expectations (3s launch, 60fps scrolling, 100ms input response)

**Rationale:** Users choose a native app over a browser tab for better integration and control. The app must deliver on that promise.

### IV. Simplicity Over Features

When in doubt, leave it out. Start with the minimum viable implementation and add complexity only when justified by user need.

**Requirements:**
- New features MUST be justified against the core use case (text-first YouTube browsing)
- Every UI element MUST earn its place—remove anything that doesn't serve the user
- Prefer CSS-only solutions over JavaScript where possible
- Prefer built-in WebKit/AppKit capabilities over third-party dependencies
- V2 features (Now Playing, Menu Bar, PiP) are explicitly deferred from MVP

**Rationale:** The iPod's power came from what it removed, not what it added. Complexity is the enemy of the focused experience TubePod provides.

### V. Graceful Degradation

The app MUST handle failures, changes, and edge cases without crashing or losing user trust.

**Requirements:**
- YouTube DOM changes MUST be handled gracefully—missing elements should not crash the app
- CSS selectors MUST prefer semantic, stable identifiers (`#secondary`, `[is-shorts]`) over obfuscated class names
- Network failures MUST display YouTube's native error states and recover automatically
- Authentication failures MUST provide clear user guidance
- All errors MUST be user-friendly, never exposing technical details or stack traces

**Rationale:** YouTube's website changes frequently. The app must be resilient to changes outside our control.

## Technical Constraints

**Platform:** macOS 13.0 (Ventura) or later
**Language:** Swift 5.9+ with SwiftUI
**WebView:** WKWebView with WKUserContentController for CSS/JS injection
**Storage:** UserDefaults for preferences, WKWebView cookies for YouTube session
**Distribution:** Direct distribution (notarized DMG), not Mac App Store initially
**Sandbox:** App Sandbox enabled with outgoing network connections only

**Forbidden:**
- Third-party YouTube API wrappers or unofficial backends (Invidious, Piped, yt-dlp)
- Video downloading or caching libraries
- Ad-blocking frameworks or content filtering that affects YouTube ads
- Electron, Tauri, or other cross-platform frameworks—this is a native macOS app

## Development Workflow

**Spec-Driven Development:**
1. All features begin with a specification (`/speckit.specify`)
2. Specifications are clarified before planning (`/speckit.clarify`)
3. Implementation plans are created before coding (`/speckit.plan`)
4. Tasks are generated from plans (`/speckit.tasks`)
5. Implementation follows tasks in priority order (`/speckit.implement`)

**Quality Gates:**
- Constitution Check MUST pass before implementation planning begins
- All functional requirements MUST map to testable acceptance scenarios
- CSS injection MUST be tested against current YouTube DOM structure
- Window management MUST be tested across multiple displays and Spaces

**Code Standards:**
- Swift code follows Apple's Swift API Design Guidelines
- SwiftUI views are small and focused (one view, one purpose)
- CSS is organized by page type (home, watch, subscriptions) and well-commented
- JavaScript bridge code is minimal and defensive

## Governance

This constitution supersedes all other project documentation when conflicts arise.

**Amendment Process:**
1. Proposed changes MUST be documented with rationale
2. Changes to NON-NEGOTIABLE principles require explicit stakeholder approval
3. Version number MUST be incremented per semantic versioning rules
4. All dependent documents MUST be updated to reflect amendments

**Compliance:**
- All code reviews MUST verify constitution compliance
- New features MUST cite which principles they satisfy
- Violations MUST be documented in Complexity Tracking with justification

**Version**: 1.0.0 | **Ratified**: 2026-01-21 | **Last Amended**: 2026-01-21
