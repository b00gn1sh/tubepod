# JavaScript Bridge Contract

**Date**: 2026-01-21
**Purpose**: Define the message interface between injected JavaScript and Swift via `WKScriptMessageHandler`.

## Overview

TubePod uses a bidirectional bridge:
- **JS → Swift**: `window.webkit.messageHandlers.tubepod.postMessage()`
- **Swift → JS**: `webView.evaluateJavaScript("window.TubePod.methodName()")`

## Message Protocol

### JS → Swift Messages

All messages sent from JavaScript to Swift follow this structure:

```typescript
interface TubePodMessage {
  type: MessageType;
  data?: any;
}

type MessageType =
  | "videoState"    // Periodic playback state update
  | "videoClick"    // User clicked a video link
  | "navigation"    // Page navigation occurred
  | "error";        // JavaScript error caught
```

#### Message: `videoState`

**Trigger**: Sent every 1 second while on a watch page.

```typescript
interface VideoStateMessage {
  type: "videoState";
  data: {
    videoId: string | null;      // YouTube video ID (11 chars)
    title: string | null;        // Video title from DOM
    channel: string | null;      // Channel name from DOM
    currentTime: number;         // Seconds, 0 if no video
    duration: number;            // Seconds, 0 if no video
    paused: boolean;             // true if paused or no video
  };
}
```

**Swift Handler**: Update `AppState.currentVideoInfo`

---

#### Message: `videoClick`

**Trigger**: User clicks a video link (before navigation).

```typescript
interface VideoClickMessage {
  type: "videoClick";
  data: {
    href: string;                // Full URL of clicked link
    videoId: string | null;      // Extracted video ID if parseable
  };
}
```

**Swift Handler**: Log for analytics (future), optionally intercept for mini-player.

---

#### Message: `navigation`

**Trigger**: YouTube SPA navigation detected.

```typescript
interface NavigationMessage {
  type: "navigation";
  data: {
    url: string;                 // New URL after navigation
    pageType: PageType;          // Detected page category
  };
}

type PageType =
  | "home"
  | "watch"
  | "subscriptions"
  | "history"
  | "channel"
  | "search"
  | "other";
```

**Swift Handler**: Update `AppState.currentURL`, trigger CSS re-injection if needed.

---

#### Message: `error`

**Trigger**: JavaScript error in TubePod code.

```typescript
interface ErrorMessage {
  type: "error";
  data: {
    message: string;
    stack?: string;
  };
}
```

**Swift Handler**: Log to console (debug), ignore gracefully (constitution principle V).

---

### Swift → JS Commands

Commands invoked via `webView.evaluateJavaScript()`:

#### `window.TubePod.play()`

**Purpose**: Start video playback.
**Returns**: `void`
**Behavior**: Finds `<video>` element and calls `.play()`

---

#### `window.TubePod.pause()`

**Purpose**: Pause video playback.
**Returns**: `void`
**Behavior**: Finds `<video>` element and calls `.pause()`

---

#### `window.TubePod.togglePlayPause()`

**Purpose**: Toggle play/pause state.
**Returns**: `void`
**Behavior**: Calls `.play()` if paused, `.pause()` if playing.

---

#### `window.TubePod.seek(seconds: number)`

**Purpose**: Seek relative to current position.
**Parameter**: `seconds` - Positive (forward) or negative (backward)
**Returns**: `void`
**Behavior**: Adjusts `video.currentTime += seconds`

---

#### `window.TubePod.setVolume(level: number)`

**Purpose**: Set volume level.
**Parameter**: `level` - 0.0 (muted) to 1.0 (full)
**Returns**: `void`
**Behavior**: Sets `video.volume = clamp(level, 0, 1)`

---

#### `window.TubePod.getCurrentVideo()`

**Purpose**: Get current video state synchronously.
**Returns**: `VideoStateData | null`
**Behavior**: Returns same structure as `videoState` message data.

---

## JavaScript Implementation

The following JavaScript is injected via `WKUserScript`:

```javascript
(function() {
  window.TubePod = {
    getCurrentVideo: function() {
      var video = document.querySelector('video');
      var titleEl = document.querySelector('h1.ytd-watch-metadata yt-formatted-string');
      var channelEl = document.querySelector('#channel-name a');

      return {
        videoId: new URLSearchParams(window.location.search).get('v'),
        title: titleEl ? titleEl.textContent : null,
        channel: channelEl ? channelEl.textContent : null,
        currentTime: video ? video.currentTime : 0,
        duration: video ? video.duration : 0,
        paused: video ? video.paused : true
      };
    },

    play: function() {
      var video = document.querySelector('video');
      if (video) video.play();
    },

    pause: function() {
      var video = document.querySelector('video');
      if (video) video.pause();
    },

    togglePlayPause: function() {
      var video = document.querySelector('video');
      if (video) {
        video.paused ? video.play() : video.pause();
      }
    },

    seek: function(seconds) {
      var video = document.querySelector('video');
      if (video) video.currentTime += seconds;
    },

    setVolume: function(level) {
      var video = document.querySelector('video');
      if (video) video.volume = Math.max(0, Math.min(1, level));
    }
  };

  // Periodic state updates
  setInterval(function() {
    var info = window.TubePod.getCurrentVideo();
    if (info.videoId) {
      window.webkit.messageHandlers.tubepod.postMessage({
        type: 'videoState',
        data: info
      });
    }
  }, 1000);

  // Navigation detection
  var lastUrl = location.href;
  new MutationObserver(function() {
    if (location.href !== lastUrl) {
      lastUrl = location.href;
      window.webkit.messageHandlers.tubepod.postMessage({
        type: 'navigation',
        data: {
          url: location.href,
          pageType: detectPageType(location.href)
        }
      });
    }
  }).observe(document.body, { childList: true, subtree: true });

  function detectPageType(url) {
    if (url.includes('/watch')) return 'watch';
    if (url.includes('/feed/subscriptions')) return 'subscriptions';
    if (url.includes('/feed/history')) return 'history';
    if (url.includes('/results')) return 'search';
    if (url.includes('/@') || url.includes('/channel/')) return 'channel';
    if (url === 'https://www.youtube.com/' || url === 'https://www.youtube.com') return 'home';
    return 'other';
  }
})();
```

## Swift Implementation

### Message Handler

```swift
class WebViewCoordinator: NSObject, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let type = body["type"] as? String else { return }

        switch type {
        case "videoState":
            handleVideoState(body["data"] as? [String: Any])
        case "videoClick":
            handleVideoClick(body["data"] as? [String: Any])
        case "navigation":
            handleNavigation(body["data"] as? [String: Any])
        case "error":
            handleError(body["data"] as? [String: Any])
        default:
            break // Ignore unknown messages (graceful degradation)
        }
    }
}
```

### Command Invocation

```swift
extension YouTubeWebView {
    func togglePlayPause() {
        webView.evaluateJavaScript("window.TubePod.togglePlayPause()")
    }

    func seek(seconds: Double) {
        webView.evaluateJavaScript("window.TubePod.seek(\(seconds))")
    }

    func setVolume(_ level: Double) {
        webView.evaluateJavaScript("window.TubePod.setVolume(\(level))")
    }
}
```

## Error Handling

Per constitution principle V (Graceful Degradation):

1. **Missing video element**: Commands silently no-op
2. **Invalid message format**: Ignored, logged in debug builds
3. **JavaScript exceptions**: Caught and reported via `error` message
4. **Selector changes**: Functions return null/default values, don't crash
