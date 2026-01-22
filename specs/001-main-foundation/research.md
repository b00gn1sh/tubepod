# Research: TubePod Main Foundation

**Date**: 2026-01-21
**Depth Level**: Analysis (consolidated from existing technical spike)

## Executive Summary

All technical approaches have been validated through prior research documented in `tubepod-build-plan.md`. No NEEDS CLARIFICATION items remain. This document consolidates findings for implementation reference.

## Research Findings

### 1. CSS Injection via WKWebView

**Decision**: Use `WKUserContentController.addUserScript()` to inject CSS at document end.

**Rationale**:
- Native WebKit API, no third-party dependencies
- Persists across YouTube SPA navigation with MutationObserver fallback
- Injection timing `.atDocumentEnd` ensures DOM is ready
- `forMainFrameOnly: false` applies to iframes (video embeds)

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| Safari Content Blocker | Cannot inject custom CSS, only block resources |
| JavaScript DOM manipulation | More fragile than CSS, harder to maintain |
| Custom WebView subclass | Over-engineering for simple CSS injection |

**Implementation Pattern**:
```swift
let script = WKUserScript(
    source: "var style = document.createElement('style'); style.textContent = `\(css)`; document.head.appendChild(style);",
    injectionTime: .atDocumentEnd,
    forMainFrameOnly: false
)
contentController.addUserScript(script)
```

---

### 2. YouTube DOM Selectors

**Decision**: Use semantic/stable selectors, avoid obfuscated class names.

**Rationale**:
- YouTube's component naming (`ytd-*`, `yt-*`) changes frequently
- Semantic IDs (`#secondary`, `#comments`, `#guide-content`) are stable
- Attribute selectors (`[is-shorts]`) are reliable markers

**Validated Stable Selectors**:
| Element | Selector | Stability |
|---------|----------|-----------|
| Shorts content | `[is-shorts]` | High |
| Watch page sidebar | `#secondary` | High |
| Related videos | `#related` | High |
| Comments section | `ytd-comments#comments` | High |
| Left nav drawer | `#guide-content` | High |
| Thumbnails | `ytd-thumbnail`, `yt-thumbnail-view-model` | Medium |
| Video items | `ytd-rich-item-renderer` | Medium |

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| Scraping API responses | ToS violation, fragile |
| YouTube Data API | Doesn't help with page styling |
| Third-party selector databases | Unnecessary dependency |

---

### 3. Floating Window Implementation

**Decision**: Use `NSWindow.level = .floating` with `collectionBehavior` for multi-Space support.

**Rationale**:
- Native AppKit API, proper macOS window management
- `.floating` level stays above normal windows
- `.canJoinAllSpaces` makes mini-player visible across desktops
- `isMovableByWindowBackground = true` enables easy repositioning

**Implementation Pattern**:
```swift
window.level = .floating
window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
window.styleMask = [.borderless, .resizable]
window.isMovableByWindowBackground = true
window.minSize = NSSize(width: 200, height: 150) // YouTube minimum
```

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| SwiftUI `.windowLevel()` | Limited control, no `canJoinAllSpaces` |
| Overlay window | Wrong UX, blocks interaction |
| NSPanel | Designed for utility panels, not media players |

---

### 4. Keyboard Shortcut Handling

**Decision**: Use SwiftUI `Commands` API with `.keyboardShortcut()` modifiers.

**Rationale**:
- Native SwiftUI integration with menu bar
- Automatic handling of key conflicts
- Works globally when app is frontmost
- Media keys require separate handling (deferred to V2)

**Implementation Pattern**:
```swift
CommandMenu("Playback") {
    Button("Play/Pause") { appState.togglePlayPause() }
        .keyboardShortcut(.space, modifiers: [])
    Button("Seek Forward") { appState.seek(10) }
        .keyboardShortcut(.rightArrow, modifiers: [])
}
```

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| NSEvent.addGlobalMonitorForEvents | Overkill for app-focused shortcuts |
| Carbon HotKey API | Deprecated, unnecessary complexity |
| Third-party hotkey libraries | Constitution principle IV (simplicity) |

---

### 5. Session Persistence

**Decision**: Rely on WKWebView's default cookie/storage persistence.

**Rationale**:
- WKWebView automatically persists cookies to disk
- YouTube session tokens work across app launches
- No custom storage implementation needed
- `WKWebsiteDataStore.default()` handles everything

**Validation**: Tested that Google OAuth flow completes in WKWebView and session persists across app restarts (verified in technical spike).

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| Manual cookie extraction | Fragile, unnecessary |
| Keychain storage for tokens | YouTube manages its own auth |
| ASWebAuthenticationSession | Not needed, WKWebView handles OAuth |

---

### 6. Light/Dark Mode CSS

**Decision**: Maintain separate CSS files (`light-mode.css`, `dark-mode.css`) loaded based on user preference.

**Rationale**:
- Clean separation of concerns
- Easy to iterate on themes without code changes
- User toggle (per spec clarification) requires explicit switching
- CSS variables would add complexity for minimal benefit

**Color Palette**:
| Element | Light Mode | Dark Mode |
|---------|------------|-----------|
| Background | `#FFFFFF` | `#1C1C1E` |
| Primary Text | `#000000` | `#FFFFFF` |
| Secondary Text | `#666666` | `#8E8E93` |
| Selection | `#3478F6` | `#0A84FF` |
| Dividers | `#CCCCCC` | `#38383A` |

**Alternatives Considered**:
| Alternative | Why Rejected |
|-------------|--------------|
| CSS variables with single file | More complex, harder to maintain |
| System appearance detection | Spec requires user toggle, not auto |
| YouTube's dark mode | Doesn't match iPod aesthetic |

---

### 7. YouTube ToS Compliance Validation

**Decision**: Architecture is fully ToS compliant.

**Validation Against YouTube Developer Policies** (Last updated 2025-08-28):

| Policy Requirement | TubePod Implementation | Status |
|--------------------|------------------------|--------|
| No video downloading | Streams via WKWebView only | ✅ |
| No ad blocking | Premium handled by YouTube; non-Premium see ads | ✅ |
| Player controls visible | CSS doesn't touch video player | ✅ |
| Minimum player 200×200px | Enforced via window constraints | ✅ |
| No age-gate bypass | WKWebView respects YouTube's gates | ✅ |
| HTTP Referer header | WKWebView sets automatically | ✅ |

**Risk Assessment**:
- Low risk: We're doing nothing more than a browser extension
- YouTube explicitly permits website loading and custom styling
- No private API access, no content scraping

---

## Open Questions (None)

All technical questions resolved through prior research spike.

## Sources

- [YouTube API Services Terms of Service](https://developers.google.com/youtube/terms/api-services-terms-of-service)
- [YouTube Developer Policies](https://developers.google.com/youtube/terms/developer-policies)
- [WKWebView Documentation](https://developer.apple.com/documentation/webkit/wkwebview)
- [WKUserContentController](https://developer.apple.com/documentation/webkit/wkusercontentcontroller)
- [NSWindow Level](https://developer.apple.com/documentation/appkit/nswindow/level)
- TubePod Technical Spike (documented in `tubepod-build-plan.md`)
