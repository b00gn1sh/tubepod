---
name: youtube-platform-expert
description: Expert guidance for building YouTube applications that remain compliant with YouTube Terms of Service and API policies. Use when designing YouTube integrations, fetching video data, implementing playback, or ensuring an app stays "above board" with Google/YouTube policies. Covers YouTube Data API v3, oEmbed, iframe embeds, and ToS-compliant architecture patterns.
---

# YouTube Platform Expert

Expert guidance for building ethical, ToS-compliant YouTube applications.

## Core Compliance Principles

### What YouTube Allows
- **YouTube Data API v3**: Search, video metadata, channel info, playlists (requires API key)
- **oEmbed API**: No API key needed, returns embed HTML and basic metadata
- **Official iframe embeds**: `youtube.com/embed/{videoId}` or `youtube-nocookie.com/embed/{videoId}`
- **Deep linking**: Opening videos in YouTube app or browser
- **User's own subscriptions/history**: Via OAuth with proper scopes

### What Crosses the Line
- Downloading/caching video content locally
- Stripping or blocking ads programmatically
- Circumventing age restrictions or regional blocks
- Scraping YouTube pages directly (violates ToS)
- Modifying the iframe embed behavior to remove YouTube UI
- Caching video streams or thumbnails beyond API guidelines

## API Architecture

### YouTube Data API v3 (Primary)

```
Base URL: https://www.googleapis.com/youtube/v3/
Auth: API Key (read-only public data) or OAuth 2.0 (user-specific data)
Quota: 10,000 units/day default (requests cost 1-100 units each)
```

Key endpoints for a minimal player:
- `search`: Find videos (100 units/call - expensive)
- `videos`: Get video details, duration, thumbnails (1 unit/call)
- `channels`: Channel metadata (1 unit/call)
- `subscriptions`: User's subscribed channels (OAuth required)

### oEmbed API (No Auth Required)

```
GET https://www.youtube.com/oembed?url={video_url}&format=json
```

Returns: title, author, thumbnail_url, embed HTML. No quota limits. Ideal for basic metadata without API key.

### Thumbnail URLs (Direct Access Allowed)

```
https://img.youtube.com/vi/{videoId}/default.jpg      (120x90)
https://img.youtube.com/vi/{videoId}/mqdefault.jpg   (320x180)
https://img.youtube.com/vi/{videoId}/hqdefault.jpg   (480x360)
https://img.youtube.com/vi/{videoId}/sddefault.jpg   (640x480)
https://img.youtube.com/vi/{videoId}/maxresdefault.jpg (1280x720, may not exist)
```

## Playback Implementation

### Compliant Playback Options

1. **WKWebView with iframe embed** (Recommended for mini player)
   - Load `youtube.com/embed/{videoId}` or `youtube-nocookie.com/embed/{videoId}`
   - Use `youtube-nocookie.com` for enhanced privacy mode
   - Supports URL parameters for customization

2. **YouTube IFrame Player API**
   - JavaScript API for embed control (play, pause, seek)
   - Works within WKWebView
   - Allows state callbacks and event handling

3. **Deep link to YouTube app**
   - `youtube://watch?v={videoId}` opens native YouTube app
   - Fallback to `https://youtube.com/watch?v={videoId}`

### Embed URL Parameters

```
?autoplay=1          Start playing immediately (user gesture required)
&controls=1          Show playback controls (required by ToS)
&modestbranding=1    Minimal YouTube branding
&rel=0               Don't show related videos at end (deprecated but partially works)
&playsinline=1       Play inline on iOS
&enablejsapi=1       Enable JavaScript API control
&origin={your-domain} Required for JS API security
```

**Never use**: `controls=0` to hide controls entirely (ToS violation).

## Quota Management Strategy

Daily quota is precious (10,000 units). Optimize:

1. **Cache metadata locally** with reasonable TTL (video titles rarely change)
2. **Use oEmbed** for basic info (zero quota cost)
3. **Batch requests** with `id` parameter: `videos?id=vid1,vid2,vid3` (still 1 unit)
4. **Avoid search endpoint** when possible (100 units each)
5. **Store video IDs** user has viewed to avoid re-fetching

## Authentication Patterns

### API Key Only (Public Data)
- Sufficient for: search, public video metadata, channel info
- Limitations: No access to user subscriptions, watch history, or liked videos

### OAuth 2.0 (User Data)
Scopes for a minimal player:
- `youtube.readonly`: Read user's channel and subscriptions
- `youtube.force-ssl`: Required for all API access

User must explicitly grant access. Store refresh tokens securely in Keychain.

## Building a "Clean" YouTube Experience

### What You CAN Do
- Display video lists as simple text (title, channel, duration)
- Show one thumbnail at a time on selection
- Play videos via official embed with standard controls
- Let users browse their subscriptions (with OAuth)
- Implement keyboard navigation (play/pause/seek)

### What Makes It "Above Board"
- Ads still play (you're not blocking them)
- YouTube branding visible on player
- Users can still click through to youtube.com
- No content downloading or offline playback
- No circumventing premium features

## Error Handling

Common API errors:
- `403 quotaExceeded`: Wait until quota resets (Pacific midnight)
- `403 forbidden`: API key restrictions or ToS violation
- `404 videoNotFound`: Video deleted or private
- `401 unauthorized`: OAuth token expired, refresh it

## Rate Limiting Best Practices

- Implement exponential backoff on errors
- Cache aggressively (titles/thumbnails don't change)
- Debounce search queries (user typing)
- Prefetch next page of results during idle time
