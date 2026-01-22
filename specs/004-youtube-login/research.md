# Research: YouTube Account Login

**Branch**: `004-youtube-login` | **Date**: 2026-01-22 | **Spec**: [spec.md](spec.md)

## Summary

This document captures research findings for implementing YouTube account login via Google OAuth 2.0, enabling users to view their subscription feed alongside trending videos.

---

## 1. Google OAuth 2.0 for macOS Desktop Apps

### Authentication Flow

**Recommended Approach**: Authorization Code Flow with PKCE (Proof Key for Code Exchange)

PKCE is required for native desktop applications as they cannot securely store client secrets. The flow:

1. Generate cryptographic `code_verifier` (43-128 characters, URL-safe)
2. Create `code_challenge` = Base64URL(SHA256(code_verifier))
3. Open browser with authorization URL including `code_challenge`
4. User authenticates and grants permission
5. Google redirects to custom URL scheme with authorization code
6. Exchange code + `code_verifier` for tokens

### OAuth Client Configuration

**Client Type**: iOS (not "Desktop app")
- Google Cloud Console → APIs & Services → Credentials → OAuth 2.0 Client IDs
- Select "iOS" for Apple platform apps (includes macOS)
- Provides Bundle ID-based redirect (no client secret needed in app)

**Required Scope**: `https://www.googleapis.com/auth/youtube.readonly`
- Read-only access to YouTube account
- Sufficient for subscriptions.list and video metadata

### ASWebAuthenticationSession Implementation

```swift
import AuthenticationServices

@MainActor
final class AuthService {
    private var authSession: ASWebAuthenticationSession?

    func signIn() async throws -> AuthTokens {
        let codeVerifier = generateCodeVerifier()
        let codeChallenge = generateCodeChallenge(from: codeVerifier)

        let authURL = buildAuthorizationURL(codeChallenge: codeChallenge)
        let callbackScheme = "com.tubepod.auth" // Custom URL scheme

        return try await withCheckedThrowingContinuation { continuation in
            authSession = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: callbackScheme
            ) { callbackURL, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let url = callbackURL,
                      let code = extractAuthCode(from: url) else {
                    continuation.resume(throwing: AuthError.invalidCallback)
                    return
                }
                Task {
                    do {
                        let tokens = try await self.exchangeCodeForTokens(
                            code: code,
                            codeVerifier: codeVerifier
                        )
                        continuation.resume(returning: tokens)
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
            authSession?.presentationContextProvider = self
            authSession?.prefersEphemeralWebBrowserSession = false
            authSession?.start()
        }
    }
}
```

### Token Management

**Access Token**:
- Expires in 1 hour (3600 seconds)
- Include in API requests: `Authorization: Bearer <access_token>`

**Refresh Token**:
- Long-lived, used to obtain new access tokens
- Store securely in Keychain
- Use `access_type=offline` in auth request to receive refresh token

**Token Refresh Endpoint**:
```
POST https://oauth2.googleapis.com/token
Content-Type: application/x-www-form-urlencoded

client_id=<CLIENT_ID>&
grant_type=refresh_token&
refresh_token=<REFRESH_TOKEN>
```

### URL Scheme Registration

Add to Info.plist:
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.tubepod.auth</string>
        </array>
        <key>CFBundleURLName</key>
        <string>Google OAuth Callback</string>
    </dict>
</array>
```

---

## 2. YouTube Data API v3 - Subscriptions

### API Strategy

**Challenge**: No single endpoint returns "subscription feed" (recent videos from subscribed channels).

**Solution**: Multi-step approach:

1. **Get subscribed channels**: `subscriptions.list`
2. **Get uploads playlist ID**: Use channel ID transformation (UC→UU trick)
3. **Get recent videos**: `playlistItems.list` for each channel's uploads

### Step 1: Get Subscriptions

```
GET https://www.googleapis.com/youtube/v3/subscriptions
Authorization: Bearer <access_token>

Parameters:
- part: snippet
- mine: true
- maxResults: 50 (max per page)
- order: alphabetical (or relevance)
```

**Response** (relevant fields):
```json
{
  "items": [
    {
      "snippet": {
        "resourceId": {
          "channelId": "UCxxxxxxxxxxxxxx"
        },
        "title": "Channel Name",
        "thumbnails": { ... }
      }
    }
  ],
  "nextPageToken": "..."
}
```

**Pagination**: Use `pageToken` parameter for subsequent requests.

### Step 2: Get Uploads Playlist ID

**Optimization**: Channel IDs starting with "UC" can be converted to uploads playlist by replacing "UC" with "UU":
- Channel ID: `UCxxxxxxxxxxxxxx`
- Uploads Playlist: `UUxxxxxxxxxxxxxx`

This avoids an extra `channels.list` API call per channel (saves quota).

### Step 3: Get Recent Videos from Uploads

```
GET https://www.googleapis.com/youtube/v3/playlistItems
Authorization: Bearer <access_token>

Parameters:
- part: snippet,contentDetails
- playlistId: UUxxxxxxxxxxxxxx (uploads playlist)
- maxResults: 10 (recent videos per channel)
```

**Response** (relevant fields):
```json
{
  "items": [
    {
      "snippet": {
        "title": "Video Title",
        "channelTitle": "Channel Name",
        "publishedAt": "2026-01-22T10:00:00Z",
        "thumbnails": { ... }
      },
      "contentDetails": {
        "videoId": "dQw4w9WgXcQ"
      }
    }
  ]
}
```

### Step 4: Get Video Details (Duration, View Count)

```
GET https://www.googleapis.com/youtube/v3/videos
Authorization: Bearer <access_token>

Parameters:
- part: contentDetails,statistics
- id: videoId1,videoId2,... (up to 50 per request)
```

---

## 3. API Quota Management

### Quota Costs

| Operation | Cost per Request |
|-----------|-----------------|
| subscriptions.list | 1 unit |
| playlistItems.list | 1 unit |
| videos.list | 1 unit |
| channels.list | 1 unit |

**Daily Quota**: 10,000 units (default)

### Cost Estimation per Full Refresh

For a user with ~100 subscriptions:
- subscriptions.list: 2 requests × 1 unit = **2 units**
- playlistItems.list: 100 requests × 1 unit = **100 units** (1 per channel)
- videos.list: ~12 requests × 1 unit = **12 units** (batching 50 video IDs each)

**Total**: ~114 units per full refresh

**Daily Budget**: ~87 full refreshes possible (10,000 ÷ 114)

### Caching Strategy

| Data Type | Cache Duration | Rationale |
|-----------|---------------|-----------|
| Subscriptions list | 6 hours | Rarely changes |
| Channel metadata | 24 hours | Static data |
| Video list (per channel) | 15-30 minutes | Balances freshness vs quota |
| Video details | 1 hour | View counts update slowly |

### Optimization Techniques

1. **Batch video ID requests**: Fetch up to 50 video details per request
2. **UC→UU trick**: Skip channels.list entirely
3. **Incremental refresh**: Only fetch videos newer than last sync
4. **Prioritize active channels**: Fetch more frequently subscribed channels first
5. **Background refresh**: Update cache periodically, not on every view

---

## 4. Feed Aggregation Algorithm

### Sorting Subscription Feed

Videos from all subscribed channels should be:
1. Aggregated into single list
2. Sorted by `publishedAt` (newest first)
3. Deduplicated by video ID
4. Limited to reasonable count (e.g., 200 most recent)

### Pseudocode

```swift
func buildSubscriptionFeed(subscriptions: [Subscription]) async -> [Video] {
    var allVideos: [Video] = []

    // Fetch recent videos from each channel (parallel)
    await withTaskGroup(of: [Video].self) { group in
        for subscription in subscriptions {
            group.addTask {
                let playlistId = subscription.channelId.replacingOccurrences(of: "UC", with: "UU")
                return await fetchRecentVideos(playlistId: playlistId, limit: 10)
            }
        }
        for await videos in group {
            allVideos.append(contentsOf: videos)
        }
    }

    // Sort by publish date, deduplicate, limit
    return allVideos
        .sorted { $0.publishedAt > $1.publishedAt }
        .unique(by: \.id)
        .prefix(200)
}
```

---

## 5. Error Handling

### Common OAuth Errors

| Error | Cause | Recovery |
|-------|-------|----------|
| `invalid_grant` | Refresh token expired/revoked | Re-authenticate user |
| `access_denied` | User denied permission | Show permission explanation |
| `invalid_client` | Wrong client ID/bundle ID | Check configuration |

### Common API Errors

| Status | Error | Recovery |
|--------|-------|----------|
| 401 | Token expired | Refresh token, retry |
| 403 | Quota exceeded | Show message, wait until reset |
| 403 | API not enabled | Enable YouTube Data API v3 |
| 404 | Resource not found | Skip item, log warning |

### Graceful Degradation

- **Network offline**: Show cached feed with "Last updated: X" timestamp
- **Auth expired**: Prompt re-login, continue showing trending
- **Quota exceeded**: Fall back to trending only, inform user
- **Partial failure**: Show available videos, log failed channels

---

## 6. Security Considerations

### Token Storage

- **Access token**: Keychain (existing KeychainService)
- **Refresh token**: Keychain (existing KeychainService)
- **User profile**: UserDefaults (non-sensitive: name, avatar URL)

### PKCE Requirements

- `code_verifier`: Generate using `SecRandomCopyBytes` (cryptographically secure)
- `code_challenge`: SHA256 hash, Base64URL encoded (no padding)
- Never log or persist `code_verifier` beyond the auth flow

### Consent Screen

- Request minimal scopes (`youtube.readonly`)
- Clear explanation of data access in app UI
- Provide sign-out option to revoke access

---

## 7. Implementation Checklist

### Google Cloud Console Setup

- [ ] Create OAuth 2.0 Client ID (iOS type)
- [ ] Set Bundle ID to match app
- [ ] Enable YouTube Data API v3
- [ ] Configure OAuth consent screen

### App Configuration

- [ ] Register custom URL scheme in Info.plist
- [ ] Add entitlements for ASWebAuthenticationSession
- [ ] Store Client ID in configuration (not in source code)

### Code Implementation

- [ ] AuthService with PKCE flow
- [ ] Token refresh mechanism
- [ ] Subscriptions fetch with pagination
- [ ] Video aggregation and sorting
- [ ] Caching layer with TTL
- [ ] Error handling and retry logic

---

## 8. Open Questions Resolved

| Question | Resolution |
|----------|------------|
| Single subscription feed endpoint? | No - use multi-step approach |
| Client type for macOS? | iOS (handles Apple platforms) |
| Quota sufficient for daily use? | Yes - ~87 refreshes/day possible |
| Skip channels.list? | Yes - UC→UU trick works |

---

## References

- [Google OAuth 2.0 for Mobile & Desktop Apps](https://developers.google.com/identity/protocols/oauth2/native-app)
- [YouTube Data API v3 Reference](https://developers.google.com/youtube/v3/docs)
- [ASWebAuthenticationSession Documentation](https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsession)
- [PKCE RFC 7636](https://datatracker.ietf.org/doc/html/rfc7636)
