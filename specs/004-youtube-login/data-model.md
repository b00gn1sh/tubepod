# Data Model: YouTube Account Login

**Branch**: `004-youtube-login` | **Date**: 2026-01-22 | **Spec**: [spec.md](spec.md)

## Overview

This document defines the data models for YouTube account login, extending existing models where possible.

---

## 1. Existing Models (To Extend)

### AuthState (Extend)

**File**: `TubePodPackage/Sources/TubePodFeature/Models/AuthState.swift`

Add `avatarURL` field for user profile display:

```swift
public struct AuthState: Equatable, Sendable {
    // Existing fields...
    public var isSignedIn: Bool
    public var accessToken: String?
    public var refreshToken: String?
    public var expiresAt: Date?
    public var userEmail: String?
    public var userName: String?

    // NEW: User's Google profile picture URL
    public var avatarURL: URL?
}
```

### Video (No Changes)

**File**: `TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift`

Existing `Video` model is sufficient for subscription feed videos. Already includes:
- `id`, `title`, `channelName`, `channelId`
- `duration`, `viewCount`, `publishedAt`
- `thumbnailURL`, `isUnavailable`

### Channel (No Changes)

**File**: `TubePodPackage/Sources/TubePodFeature/Models/Channel.swift`

Existing `Channel` model is sufficient for subscriptions. Already includes:
- `id`, `name`, `thumbnailURL`
- `subscriberCount`, `videoCount`

---

## 2. New Models

### FeedType

**File**: `TubePodPackage/Sources/TubePodFeature/Models/FeedType.swift`

Enum for the segmented control feed selection:

```swift
import Foundation

/// Represents the selected video feed type
public enum FeedType: String, CaseIterable, Identifiable, Sendable {
    case trending = "Trending"
    case subscriptions = "Subscriptions"

    public var id: String { rawValue }

    /// SF Symbol icon for the feed type
    public var icon: String {
        switch self {
        case .trending:
            return "chart.line.uptrend.xyaxis"
        case .subscriptions:
            return "person.2"
        }
    }
}
```

### Subscription

**File**: `TubePodPackage/Sources/TubePodFeature/Models/Subscription.swift`

Represents a user's YouTube subscription (channel they follow):

```swift
import Foundation

/// A YouTube channel subscription
public struct Subscription: Identifiable, Equatable, Hashable, Codable, Sendable {
    /// Subscription resource ID (from subscriptions.list)
    public let id: String

    /// Channel ID (starts with "UC")
    public let channelId: String

    /// Channel display name
    public let channelName: String

    /// Channel avatar/thumbnail URL
    public let thumbnailURL: URL?

    /// When the subscription was created
    public let subscribedAt: Date?

    public init(
        id: String,
        channelId: String,
        channelName: String,
        thumbnailURL: URL? = nil,
        subscribedAt: Date? = nil
    ) {
        self.id = id
        self.channelId = channelId
        self.channelName = channelName
        self.thumbnailURL = thumbnailURL
        self.subscribedAt = subscribedAt
    }

    /// Uploads playlist ID (UC → UU transformation)
    public var uploadsPlaylistId: String {
        channelId.replacingOccurrences(of: "UC", with: "UU")
    }
}
```

### SubscriptionFeed

**File**: `TubePodPackage/Sources/TubePodFeature/Models/SubscriptionFeed.swift`

Container for the aggregated subscription feed with caching metadata:

```swift
import Foundation

/// Aggregated subscription feed with metadata
public struct SubscriptionFeed: Equatable, Sendable {
    /// List of videos from subscribed channels
    public let videos: [Video]

    /// List of subscriptions used to build this feed
    public let subscriptions: [Subscription]

    /// When this feed was last refreshed
    public let lastRefreshed: Date

    /// Whether the feed is currently refreshing
    public var isRefreshing: Bool

    public init(
        videos: [Video] = [],
        subscriptions: [Subscription] = [],
        lastRefreshed: Date = Date(),
        isRefreshing: Bool = false
    ) {
        self.videos = videos
        self.subscriptions = subscriptions
        self.lastRefreshed = lastRefreshed
        self.isRefreshing = isRefreshing
    }

    /// Empty feed placeholder
    public static let empty = SubscriptionFeed()

    /// Time since last refresh
    public var timeSinceRefresh: TimeInterval {
        Date().timeIntervalSince(lastRefreshed)
    }

    /// Human-readable last refresh time
    public var lastRefreshedFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastRefreshed, relativeTo: Date())
    }
}
```

### OAuthTokens

**File**: `TubePodPackage/Sources/TubePodFeature/Models/OAuthTokens.swift`

Token response from Google OAuth:

```swift
import Foundation

/// OAuth token response from Google
public struct OAuthTokens: Codable, Sendable {
    public let accessToken: String
    public let refreshToken: String?
    public let expiresIn: Int
    public let tokenType: String
    public let scope: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
        case scope
    }

    /// Calculate expiry date from expiresIn
    public var expiresAt: Date {
        Date().addingTimeInterval(TimeInterval(expiresIn))
    }
}
```

### GoogleUserInfo

**File**: `TubePodPackage/Sources/TubePodFeature/Models/GoogleUserInfo.swift`

User profile from Google userinfo endpoint:

```swift
import Foundation

/// User profile information from Google
public struct GoogleUserInfo: Codable, Sendable {
    public let id: String
    public let email: String
    public let name: String
    public let picture: String?

    /// Profile picture URL
    public var pictureURL: URL? {
        picture.flatMap { URL(string: $0) }
    }
}
```

---

## 3. API Response Models

### SubscriptionsListResponse

**File**: `TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift` (add to existing)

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

struct PageInfo: Decodable {
    let totalResults: Int
    let resultsPerPage: Int
}
```

### PlaylistItemsResponse

**File**: `TubePodPackage/Sources/TubePodFeature/Services/YouTubeAPIService.swift` (add to existing)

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

---

## 4. Cache Models

### CachedSubscriptionFeed

**File**: `TubePodPackage/Sources/TubePodFeature/Services/SubscriptionCacheService.swift`

```swift
struct CachedSubscriptionFeed: Codable {
    let videos: [Video]
    let subscriptions: [Subscription]
    let timestamp: Date

    var isExpired: Bool {
        Date().timeIntervalSince(timestamp) > 1800 // 30 minutes
    }
}

struct CachedSubscriptionsList: Codable {
    let subscriptions: [Subscription]
    let timestamp: Date

    var isExpired: Bool {
        Date().timeIntervalSince(timestamp) > 21600 // 6 hours
    }
}
```

---

## 5. State Management

### AuthService State

The `AuthService` will manage authentication state and publish changes:

```swift
@MainActor
public final class AuthService: ObservableObject {
    @Published public private(set) var authState: AuthState = .signedOut
    @Published public private(set) var isAuthenticating: Bool = false
}
```

### AppState Extensions

Add to existing `AppState`:

```swift
extension AppState {
    /// Current feed type selection
    @Published public var selectedFeedType: FeedType = .trending

    /// Subscription feed data
    @Published public var subscriptionFeed: SubscriptionFeed = .empty
}
```

---

## 6. Data Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                          User Actions                                │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         AuthService                                  │
│  - signIn() → ASWebAuthenticationSession                            │
│  - signOut() → Clear Keychain                                       │
│  - refreshTokenIfNeeded() → Token refresh                           │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        KeychainService                               │
│  - store(accessToken, refreshToken, expiresAt)                      │
│  - retrieveTokens() → (accessToken, refreshToken, expiresAt)        │
│  - clearTokens()                                                     │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      YouTubeAPIService                               │
│  - fetchSubscriptions() → [Subscription]                            │
│  - fetchSubscriptionFeed() → [Video]                                │
│  - fetchTrendingVideos() → [Video]                                  │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                          AppState                                    │
│  - authState: AuthState                                             │
│  - selectedFeedType: FeedType                                       │
│  - subscriptionFeed: SubscriptionFeed                               │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                           Views                                      │
│  - YouTubeAccountButton (title bar)                                 │
│  - FeedSegmentControl (below title bar)                             │
│  - Video list (trending or subscriptions)                           │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 7. Persistence Strategy

| Data | Storage | TTL | Notes |
|------|---------|-----|-------|
| Access Token | Keychain | 1 hour | Auto-refresh before expiry |
| Refresh Token | Keychain | Indefinite | Until revoked/sign out |
| User Profile | UserDefaults | Until sign out | Name, email, avatar URL |
| Subscriptions List | UserDefaults (JSON) | 6 hours | Cache for quick app launch |
| Subscription Feed | Memory only | 30 minutes | Too large for disk |
| Trending Videos | Memory only | 15 minutes | Frequently updated |

---

## 8. Model Relationships

```
AuthState
    │
    └── OAuthTokens (during sign-in)
    └── GoogleUserInfo (fetched after sign-in)

SubscriptionFeed
    │
    ├── [Subscription] (channels user follows)
    │       │
    │       └── uploadsPlaylistId (derived from channelId)
    │
    └── [Video] (aggregated from all subscriptions)

FeedType
    │
    ├── .trending → fetchTrendingVideos()
    └── .subscriptions → fetchSubscriptionFeed()
```
