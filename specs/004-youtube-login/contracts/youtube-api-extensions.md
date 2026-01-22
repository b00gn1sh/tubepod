# Contract: YouTubeAPIService Extensions

**Branch**: `004-youtube-login` | **Date**: 2026-01-22

## Overview

Extensions to the existing `YouTubeAPIService` for authenticated subscription-related operations.

---

## New Methods

### fetchSubscriptions()

Fetch user's YouTube subscriptions (channels they follow).

```swift
public func fetchSubscriptions(accessToken: String) async throws -> [Subscription]
```

**Implementation**:
1. Paginate through `subscriptions.list` endpoint:
   ```
   GET https://www.googleapis.com/youtube/v3/subscriptions
   Authorization: Bearer {accessToken}

   Parameters:
   - part: snippet
   - mine: true
   - maxResults: 50
   - order: alphabetical
   - pageToken: {nextPageToken} (for pagination)
   ```
2. Continue until no `nextPageToken`
3. Map response items to `[Subscription]`

**Returns**: Array of all user subscriptions

**Throws**: `YouTubeAPIError.notAuthenticated`, `YouTubeAPIError.quotaExceeded`, `YouTubeAPIError.networkError`

**Quota Cost**: 1 unit per 50 subscriptions

---

### fetchSubscriptionFeed()

Build aggregated feed from all subscribed channels.

```swift
public func fetchSubscriptionFeed(
    subscriptions: [Subscription],
    accessToken: String,
    videosPerChannel: Int = 10,
    maxTotalVideos: Int = 200
) async throws -> [Video]
```

**Implementation**:
1. For each subscription in parallel (using TaskGroup):
   a. Get uploads playlist ID: `channelId.replacingOccurrences(of: "UC", with: "UU")`
   b. Fetch recent videos via `playlistItems.list`:
      ```
      GET https://www.googleapis.com/youtube/v3/playlistItems
      Authorization: Bearer {accessToken}

      Parameters:
      - part: snippet,contentDetails
      - playlistId: {uploadsPlaylistId}
      - maxResults: {videosPerChannel}
      ```
2. Collect all video IDs from responses
3. Batch fetch video details (duration, viewCount) via `videos.list`:
   ```
   GET https://www.googleapis.com/youtube/v3/videos
   Authorization: Bearer {accessToken}

   Parameters:
   - part: contentDetails,statistics
   - id: {videoId1,videoId2,...} (up to 50)
   ```
4. Merge video details into Video objects
5. Sort by `publishedAt` descending
6. Deduplicate by video ID
7. Return first `maxTotalVideos`

**Returns**: Sorted array of recent videos from subscribed channels

**Throws**: `YouTubeAPIError.notAuthenticated`, `YouTubeAPIError.quotaExceeded`, `YouTubeAPIError.networkError`

**Quota Cost**: ~1 unit per subscription + ceil(totalVideos / 50) units for details

---

### fetchChannelUploads()

Fetch recent videos from a single channel's uploads playlist.

```swift
public func fetchChannelUploads(
    channelId: String,
    accessToken: String,
    maxResults: Int = 10
) async throws -> [Video]
```

**Implementation**:
1. Convert channel ID to uploads playlist ID (UC → UU)
2. Fetch via `playlistItems.list`
3. Return mapped `[Video]` (without full details)

---

## Existing Method Updates

### fetchTrendingVideos()

Update to support pagination for 100 videos:

```swift
public func fetchTrendingVideos(
    maxResults: Int = 100,
    pageToken: String? = nil
) async throws -> (videos: [Video], nextPageToken: String?)
```

**Note**: YouTube API limits `maxResults` to 50 per request. For 100 videos, make 2 requests.

---

## Caching Strategy

| Data | Key | TTL |
|------|-----|-----|
| Subscriptions list | `subscriptions_{userId}` | 6 hours |
| Channel uploads | `uploads_{channelId}` | 30 minutes |
| Video details | `video_{videoId}` | 1 hour |
| Subscription feed | Memory only | 30 minutes |

---

## Error Handling

| HTTP Status | Error | Action |
|-------------|-------|--------|
| 401 | Token expired | Trigger token refresh, retry |
| 403 (quota) | `YouTubeAPIError.quotaExceeded` | Show message, disable API calls until tomorrow |
| 403 (forbidden) | `YouTubeAPIError.notAuthenticated` | Prompt re-authentication |
| 404 | Resource not found | Skip item, log warning |
| 5xx | Server error | Retry with exponential backoff |

---

## Concurrency

- Use `TaskGroup` for parallel channel fetches
- Limit concurrent requests to 5 to avoid rate limiting
- Use `AsyncStream` for progressive feed loading (optional enhancement)

---

## API Response Structures

### SubscriptionsListResponse

```swift
struct SubscriptionsListResponse: Decodable {
    let items: [SubscriptionItem]
    let nextPageToken: String?
    let pageInfo: PageInfo
}

struct SubscriptionItem: Decodable {
    let id: String
    let snippet: SubscriptionSnippet
}

struct SubscriptionSnippet: Decodable {
    let title: String
    let resourceId: ResourceId
    let thumbnails: Thumbnails
    let publishedAt: String?
}

struct ResourceId: Decodable {
    let channelId: String
}
```

### PlaylistItemsResponse

```swift
struct PlaylistItemsResponse: Decodable {
    let items: [PlaylistVideoItem]
    let nextPageToken: String?
}

struct PlaylistVideoItem: Decodable {
    let snippet: PlaylistItemSnippet
    let contentDetails: PlaylistContentDetails
}

struct PlaylistItemSnippet: Decodable {
    let title: String
    let channelTitle: String
    let channelId: String
    let publishedAt: String
    let thumbnails: Thumbnails
}

struct PlaylistContentDetails: Decodable {
    let videoId: String
}
```
