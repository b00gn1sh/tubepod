# YouTube Data API v3 Contract

**Branch**: `002-ipod-interface` | **Date**: 2026-01-21

This document defines the YouTube Data API v3 endpoints used by TubePod.

## Authentication

### OAuth 2.0 Flow

**Authorization URL**: `https://accounts.google.com/o/oauth2/v2/auth`

| Parameter | Value |
|-----------|-------|
| client_id | `{GOOGLE_CLIENT_ID}` |
| redirect_uri | `com.tubepod.app:/oauth2redirect` |
| response_type | `code` |
| scope | `https://www.googleapis.com/auth/youtube.readonly` |
| access_type | `offline` |
| prompt | `consent` |
| code_challenge | `{PKCE_CODE_CHALLENGE}` |
| code_challenge_method | `S256` |

**Token URL**: `https://oauth2.googleapis.com/token`

| Parameter | Value |
|-----------|-------|
| client_id | `{GOOGLE_CLIENT_ID}` |
| code | `{AUTH_CODE}` |
| grant_type | `authorization_code` |
| redirect_uri | `com.tubepod.app:/oauth2redirect` |
| code_verifier | `{PKCE_CODE_VERIFIER}` |

**Token Response**:
```json
{
  "access_token": "ya29.xxx",
  "expires_in": 3600,
  "refresh_token": "1//xxx",
  "scope": "https://www.googleapis.com/auth/youtube.readonly",
  "token_type": "Bearer"
}
```

---

## API Endpoints

### Base URL
`https://www.googleapis.com/youtube/v3`

### Common Headers
```
Authorization: Bearer {access_token}
Accept: application/json
```

---

### GET /subscriptions

Fetch user's subscribed channels.

**Request**:
```
GET /subscriptions?part=snippet&mine=true&maxResults=50&pageToken={token}
```

**Response** (simplified):
```json
{
  "items": [
    {
      "snippet": {
        "resourceId": { "channelId": "UCxxxxxx" },
        "title": "Channel Name",
        "thumbnails": {
          "default": { "url": "https://..." }
        }
      }
    }
  ],
  "nextPageToken": "CAUQAA",
  "pageInfo": { "totalResults": 150 }
}
```

**Quota Cost**: 1 unit per request

---

### GET /search (Channel Videos)

Fetch recent videos from a channel.

**Request**:
```
GET /search?part=snippet&channelId={channelId}&type=video&order=date&maxResults=25
```

**Response** (simplified):
```json
{
  "items": [
    {
      "id": { "videoId": "dQw4w9WgXcQ" },
      "snippet": {
        "title": "Video Title",
        "channelTitle": "Channel Name",
        "channelId": "UCxxxxxx",
        "publishedAt": "2026-01-20T12:00:00Z",
        "thumbnails": {
          "medium": { "url": "https://..." }
        }
      }
    }
  ]
}
```

**Quota Cost**: 100 units per request

---

### GET /videos (Video Details)

Fetch detailed video information including duration.

**Request**:
```
GET /videos?part=snippet,contentDetails,statistics&id={videoId1},{videoId2}
```

**Response** (simplified):
```json
{
  "items": [
    {
      "id": "dQw4w9WgXcQ",
      "snippet": {
        "title": "Video Title",
        "channelTitle": "Channel Name",
        "channelId": "UCxxxxxx",
        "publishedAt": "2026-01-20T12:00:00Z",
        "thumbnails": { ... }
      },
      "contentDetails": {
        "duration": "PT3M33S"
      },
      "statistics": {
        "viewCount": "1500000000"
      }
    }
  ]
}
```

**Quota Cost**: 1 unit per request (up to 50 IDs)

---

### GET /videos (Trending)

Fetch trending/popular videos.

**Request**:
```
GET /videos?part=snippet,contentDetails,statistics&chart=mostPopular&regionCode=US&maxResults=25
```

**Response**: Same as video details

**Quota Cost**: 1 unit per request

---

### GET /videos (Liked Videos)

Fetch user's liked videos.

**Request**:
```
GET /videos?part=snippet,contentDetails&myRating=like&maxResults=50
```

**Response**: Same as video details

**Quota Cost**: 1 unit per request

---

### GET /playlists

Fetch user's playlists.

**Request**:
```
GET /playlists?part=snippet,contentDetails&mine=true&maxResults=50
```

**Response** (simplified):
```json
{
  "items": [
    {
      "id": "PLxxxxxx",
      "snippet": {
        "title": "My Playlist",
        "thumbnails": { ... }
      },
      "contentDetails": {
        "itemCount": 42
      }
    }
  ]
}
```

**Quota Cost**: 1 unit per request

---

### GET /playlistItems

Fetch videos in a playlist.

**Request**:
```
GET /playlistItems?part=snippet&playlistId={playlistId}&maxResults=50&pageToken={token}
```

**Response** (simplified):
```json
{
  "items": [
    {
      "snippet": {
        "position": 0,
        "resourceId": { "videoId": "dQw4w9WgXcQ" },
        "title": "Video Title",
        "channelTitle": "Channel Name",
        "thumbnails": { ... }
      }
    }
  ],
  "nextPageToken": "CAUQAA"
}
```

**Quota Cost**: 1 unit per request

---

### GET /search (Query)

Search for videos.

**Request**:
```
GET /search?part=snippet&q={query}&type=video&maxResults=25
```

**Response**: Same as channel search

**Quota Cost**: 100 units per request

---

## oEmbed Fallback (No Auth Required)

For fetching video metadata without API key:

**Request**:
```
GET https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v={videoId}&format=json
```

**Response**:
```json
{
  "title": "Video Title",
  "author_name": "Channel Name",
  "author_url": "https://www.youtube.com/channel/UCxxxxxx",
  "thumbnail_url": "https://i.ytimg.com/vi/xxx/hqdefault.jpg"
}
```

**Limitations**: No duration, view count, or publish date

---

## Error Handling

| HTTP Code | Meaning | Action |
|-----------|---------|--------|
| 401 | Token expired | Refresh token and retry |
| 403 | Quota exceeded | Show user message, retry after midnight PT |
| 403 | Forbidden | Check scopes, re-authenticate |
| 404 | Not found | Video/channel deleted, mark unavailable |
| 429 | Rate limited | Exponential backoff |

---

## Quota Management

**Daily Quota**: 10,000 units (resets at midnight Pacific Time)

**Budget per session**:
- App launch: ~5 units (trending load)
- Browse subscriptions: ~50 units (1 subs + 1 per channel)
- Search: 100 units per search
- Playlist navigation: ~2 units per playlist

**Recommendations**:
- Cache responses for 5 minutes
- Use batch video details requests (up to 50 IDs)
- Prefer oEmbed for single video metadata
- Show quota warning at 80% usage
