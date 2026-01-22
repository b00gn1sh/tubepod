import Foundation

/// Service for fetching video data from YouTube APIs.
/// Uses oEmbed for basic metadata (no API key needed) and Data API v3 for richer features.
@MainActor
public final class YouTubeAPIService: ObservableObject {
    public static let shared = YouTubeAPIService()

    /// API key for YouTube Data API v3 (optional - enables richer features)
    @Published public var apiKey: String? {
        didSet {
            if let key = apiKey {
                UserDefaults.standard.set(key, forKey: "TubePod_YouTubeAPIKey")
            } else {
                UserDefaults.standard.removeObject(forKey: "TubePod_YouTubeAPIKey")
            }
        }
    }

    /// Whether we have an API key configured
    public var hasAPIKey: Bool { apiKey != nil && !apiKey!.isEmpty }

    private let session: URLSession
    private var cache: [String: CachedVideo] = [:]
    private let cacheExpiration: TimeInterval = 3600 // 1 hour

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)

        // Load saved API key
        self.apiKey = UserDefaults.standard.string(forKey: "TubePod_YouTubeAPIKey")
    }

    // MARK: - oEmbed API (No API Key Required)

    /// Fetch basic video metadata using oEmbed (free, no API key needed)
    public func fetchVideoViaOEmbed(videoId: String) async throws -> Video {
        let url = URL(string: "https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=\(videoId)&format=json")!

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw YouTubeAPIError.videoNotFound
        }

        let oembed = try JSONDecoder().decode(OEmbedResponse.self, from: data)

        return Video(
            id: videoId,
            title: oembed.title,
            channelName: oembed.authorName,
            channelId: nil,
            duration: nil, // oEmbed doesn't provide duration
            viewCount: nil,
            publishedAt: nil,
            thumbnailURL: URL(string: "https://img.youtube.com/vi/\(videoId)/mqdefault.jpg")
        )
    }

    // MARK: - YouTube Data API v3

    /// Fetch video details using Data API v3 (requires API key)
    public func fetchVideo(videoId: String) async throws -> Video {
        // Check cache first
        if let cached = cache[videoId], !cached.isExpired {
            return cached.video
        }

        // Try Data API if we have a key
        if let apiKey = apiKey, !apiKey.isEmpty {
            do {
                let video = try await fetchVideoViaDataAPI(videoId: videoId, apiKey: apiKey)
                cache[videoId] = CachedVideo(video: video)
                return video
            } catch {
                // Fall back to oEmbed on API failure
                print("Data API failed, falling back to oEmbed: \(error)")
            }
        }

        // Fall back to oEmbed
        let video = try await fetchVideoViaOEmbed(videoId: videoId)
        cache[videoId] = CachedVideo(video: video)
        return video
    }

    private func fetchVideoViaDataAPI(videoId: String, apiKey: String) async throws -> Video {
        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videos")!
        components.queryItems = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,statistics"),
            URLQueryItem(name: "id", value: videoId),
            URLQueryItem(name: "key", value: apiKey)
        ]

        let (data, response) = try await session.data(from: components.url!)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        if httpResponse.statusCode == 403 {
            throw YouTubeAPIError.quotaExceeded
        }

        guard httpResponse.statusCode == 200 else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        let result = try JSONDecoder().decode(VideoListResponse.self, from: data)

        guard let item = result.items.first else {
            throw YouTubeAPIError.videoNotFound
        }

        return Video(from: item)
    }

    /// Search for videos (requires API key - costs 100 units!)
    public func searchVideos(query: String, maxResults: Int = 20) async throws -> [Video] {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            throw YouTubeAPIError.noAPIKey
        }

        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/search")!
        components.queryItems = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "maxResults", value: String(maxResults)),
            URLQueryItem(name: "key", value: apiKey)
        ]

        let (data, response) = try await session.data(from: components.url!)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        let result = try JSONDecoder().decode(SearchListResponse.self, from: data)

        return result.items.compactMap { item -> Video? in
            guard let videoId = item.id.videoId else { return nil }
            return Video(
                id: videoId,
                title: item.snippet.title,
                channelName: item.snippet.channelTitle,
                channelId: item.snippet.channelId,
                duration: nil, // Search doesn't return duration
                viewCount: nil,
                publishedAt: ISO8601DateFormatter().date(from: item.snippet.publishedAt),
                thumbnailURL: URL(string: item.snippet.thumbnails.medium?.url ?? item.snippet.thumbnails.defaultThumbnail?.url ?? "")
            )
        }
    }

    /// Fetch trending/popular videos (requires API key)
    /// Supports pagination to fetch up to 100 videos (T032)
    public func fetchTrendingVideos(maxResults: Int = 25) async throws -> [Video] {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            throw YouTubeAPIError.noAPIKey
        }

        var allVideos: [Video] = []
        var pageToken: String? = nil
        let maxPerPage = min(maxResults, 50) // API max is 50 per request
        var remaining = maxResults

        repeat {
            var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videos")!
            var queryItems = [
                URLQueryItem(name: "part", value: "snippet,contentDetails,statistics"),
                URLQueryItem(name: "chart", value: "mostPopular"),
                URLQueryItem(name: "regionCode", value: "US"),
                URLQueryItem(name: "maxResults", value: String(min(remaining, maxPerPage))),
                URLQueryItem(name: "key", value: apiKey)
            ]

            if let token = pageToken {
                queryItems.append(URLQueryItem(name: "pageToken", value: token))
            }

            components.queryItems = queryItems

            let (data, response) = try await session.data(from: components.url!)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw YouTubeAPIError.networkError(underlying: nil)
            }

            if httpResponse.statusCode == 403 {
                throw YouTubeAPIError.quotaExceeded
            }

            guard httpResponse.statusCode == 200 else {
                throw YouTubeAPIError.networkError(underlying: nil)
            }

            let result = try JSONDecoder().decode(TrendingVideoListResponse.self, from: data)
            allVideos.append(contentsOf: result.items.map { Video(from: $0) })

            pageToken = result.nextPageToken
            remaining -= result.items.count

        } while pageToken != nil && remaining > 0

        return allVideos
    }

    // MARK: - Subscription Feed (T029-T031)

    /// Fetch user's subscribed channels (requires OAuth access token)
    /// - Parameter accessToken: Valid OAuth 2.0 access token
    /// - Returns: List of subscriptions with channel info
    public func fetchSubscriptions(accessToken: String) async throws -> [Subscription] {
        var allSubscriptions: [Subscription] = []
        var pageToken: String? = nil

        repeat {
            var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/subscriptions")!
            var queryItems = [
                URLQueryItem(name: "part", value: "snippet"),
                URLQueryItem(name: "mine", value: "true"),
                URLQueryItem(name: "maxResults", value: "50")
            ]

            if let token = pageToken {
                queryItems.append(URLQueryItem(name: "pageToken", value: token))
            }

            components.queryItems = queryItems

            var request = URLRequest(url: components.url!)
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw YouTubeAPIError.networkError(underlying: nil)
            }

            if httpResponse.statusCode == 401 {
                throw YouTubeAPIError.notAuthenticated
            }

            if httpResponse.statusCode == 403 {
                throw YouTubeAPIError.quotaExceeded
            }

            guard httpResponse.statusCode == 200 else {
                throw YouTubeAPIError.networkError(underlying: nil)
            }

            let result = try JSONDecoder().decode(SubscriptionsListResponse.self, from: data)

            let subscriptions = result.items.map { item in
                Subscription(
                    id: item.id,
                    channelId: item.snippet.resourceId.channelId,
                    channelName: item.snippet.title,
                    thumbnailURL: URL(string: item.snippet.thumbnails.medium?.url ?? item.snippet.thumbnails.defaultThumbnail?.url ?? "")
                )
            }

            allSubscriptions.append(contentsOf: subscriptions)
            pageToken = result.nextPageToken

        } while pageToken != nil

        return allSubscriptions
    }

    /// Fetch recent uploads from a channel's uploads playlist
    /// - Parameters:
    ///   - channelId: The channel ID (UC...) - will be converted to uploads playlist ID (UU...)
    ///   - accessToken: Valid OAuth 2.0 access token
    ///   - maxResults: Maximum number of videos to fetch (default 10)
    /// - Returns: List of videos from the channel
    public func fetchChannelUploads(channelId: String, accessToken: String, maxResults: Int = 10) async throws -> [Video] {
        // Convert channel ID to uploads playlist ID (UC... -> UU...)
        let uploadsPlaylistId = channelId.replacingOccurrences(of: "UC", with: "UU")

        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/playlistItems")!
        components.queryItems = [
            URLQueryItem(name: "part", value: "snippet,contentDetails"),
            URLQueryItem(name: "playlistId", value: uploadsPlaylistId),
            URLQueryItem(name: "maxResults", value: String(maxResults))
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        if httpResponse.statusCode == 401 {
            throw YouTubeAPIError.notAuthenticated
        }

        if httpResponse.statusCode == 403 {
            throw YouTubeAPIError.quotaExceeded
        }

        if httpResponse.statusCode == 404 {
            // Channel may not have uploads playlist or playlist is empty
            return []
        }

        guard httpResponse.statusCode == 200 else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        let result = try JSONDecoder().decode(PlaylistItemsResponse.self, from: data)

        return result.items.compactMap { item -> Video? in
            // Skip deleted/private videos
            guard item.snippet.title != "Deleted video" && item.snippet.title != "Private video" else {
                return nil
            }

            let publishedAt: Date?
            if let videoPublishedAt = item.contentDetails?.videoPublishedAt {
                publishedAt = ISO8601DateFormatter().date(from: videoPublishedAt)
            } else {
                publishedAt = ISO8601DateFormatter().date(from: item.snippet.publishedAt)
            }

            return Video(
                id: item.snippet.resourceId.videoId,
                title: item.snippet.title,
                channelName: item.snippet.channelTitle,
                channelId: item.snippet.channelId,
                duration: nil, // Playlist items don't include duration
                viewCount: nil,
                publishedAt: publishedAt,
                thumbnailURL: URL(string: item.snippet.thumbnails.medium?.url ?? item.snippet.thumbnails.defaultThumbnail?.url ?? "")
            )
        }
    }

    /// Fetch subscription feed by aggregating videos from all subscribed channels
    /// Fetches videos in parallel for better performance
    /// - Parameters:
    ///   - subscriptions: List of user's subscriptions
    ///   - accessToken: Valid OAuth 2.0 access token
    ///   - videosPerChannel: Number of videos to fetch per channel (default 5)
    /// - Returns: SubscriptionFeed with aggregated videos sorted by publish date
    public func fetchSubscriptionFeed(
        subscriptions: [Subscription],
        accessToken: String,
        videosPerChannel: Int = 5
    ) async throws -> SubscriptionFeed {
        // Fetch videos from all channels in parallel
        let videos = try await withThrowingTaskGroup(of: [Video].self) { group in
            for subscription in subscriptions {
                group.addTask {
                    do {
                        return try await self.fetchChannelUploads(
                            channelId: subscription.channelId,
                            accessToken: accessToken,
                            maxResults: videosPerChannel
                        )
                    } catch {
                        // Log error but continue with other channels
                        print("Failed to fetch uploads for \(subscription.channelName): \(error)")
                        return []
                    }
                }
            }

            var allVideos: [Video] = []
            for try await channelVideos in group {
                allVideos.append(contentsOf: channelVideos)
            }
            return allVideos
        }

        // Sort by publish date (newest first), handling nil dates
        let sortedVideos = videos.sorted { video1, video2 in
            guard let date1 = video1.publishedAt else { return false }
            guard let date2 = video2.publishedAt else { return true }
            return date1 > date2
        }

        return SubscriptionFeed(
            videos: sortedVideos,
            subscriptions: subscriptions,
            lastRefreshed: Date(),
            isRefreshing: false,
            errorMessage: nil
        )
    }

    // MARK: - Cache Management

    public func clearCache() {
        cache.removeAll()
    }

    /// Clear subscription feed cache
    public func clearSubscriptionCache() {
        subscriptionFeedCache = nil
    }

    // MARK: - Subscription Feed Cache (T033)

    private var subscriptionFeedCache: CachedSubscriptionFeed?

    /// Fetch subscription feed with caching (30-minute TTL)
    public func fetchSubscriptionFeedCached(
        subscriptions: [Subscription],
        accessToken: String,
        forceRefresh: Bool = false
    ) async throws -> SubscriptionFeed {
        // Return cached feed if valid and not forcing refresh
        if !forceRefresh,
           let cached = subscriptionFeedCache,
           !cached.isExpired {
            return cached.feed
        }

        // Fetch fresh feed
        let feed = try await fetchSubscriptionFeed(
            subscriptions: subscriptions,
            accessToken: accessToken
        )

        // Cache the result
        subscriptionFeedCache = CachedSubscriptionFeed(feed: feed)

        return feed
    }
}

// MARK: - Models

/// A YouTube video with metadata
public struct Video: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let channelName: String
    public let channelId: String?
    public let duration: TimeInterval?
    public let viewCount: Int?
    public let publishedAt: Date?
    public let thumbnailURL: URL?
    public var isUnavailable: Bool

    public init(
        id: String,
        title: String,
        channelName: String,
        channelId: String? = nil,
        duration: TimeInterval? = nil,
        viewCount: Int? = nil,
        publishedAt: Date? = nil,
        thumbnailURL: URL? = nil,
        isUnavailable: Bool = false
    ) {
        self.id = id
        self.title = title
        self.channelName = channelName
        self.channelId = channelId
        self.duration = duration
        self.viewCount = viewCount
        self.publishedAt = publishedAt
        self.thumbnailURL = thumbnailURL
        self.isUnavailable = isUnavailable
    }

    /// Formatted duration string (e.g., "12:34" or "1:02:34")
    public var formattedDuration: String? {
        guard let duration = duration else { return nil }
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    /// Formatted view count (e.g., "1.2M views")
    public var formattedViewCount: String? {
        guard let count = viewCount else { return nil }
        if count >= 1_000_000 {
            return String(format: "%.1fM views", Double(count) / 1_000_000)
        } else if count >= 1_000 {
            return String(format: "%.1fK views", Double(count) / 1_000)
        } else {
            return "\(count) views"
        }
    }

    /// YouTube watch URL
    public var watchURL: URL {
        URL(string: "https://www.youtube.com/watch?v=\(id)")!
    }

    /// YouTube embed URL
    public var embedURL: URL {
        URL(string: "https://www.youtube-nocookie.com/embed/\(id)?autoplay=1&playsinline=1&enablejsapi=1")!
    }
}

// MARK: - API Response Models

private struct OEmbedResponse: Decodable {
    let title: String
    let authorName: String
    let authorUrl: String?
    let thumbnailUrl: String?

    enum CodingKeys: String, CodingKey {
        case title
        case authorName = "author_name"
        case authorUrl = "author_url"
        case thumbnailUrl = "thumbnail_url"
    }
}

private struct VideoListResponse: Decodable {
    let items: [VideoItem]
}

/// Video list response with pagination support (for trending videos - T032)
private struct TrendingVideoListResponse: Decodable {
    let items: [VideoItem]
    let nextPageToken: String?
    let pageInfo: PageInfo?
}

private struct VideoItem: Decodable {
    let id: String
    let snippet: VideoSnippet
    let contentDetails: ContentDetails?
    let statistics: Statistics?
}

private struct VideoSnippet: Decodable {
    let title: String
    let channelTitle: String
    let channelId: String
    let publishedAt: String
    let thumbnails: Thumbnails
}

private struct ContentDetails: Decodable {
    let duration: String // ISO 8601 format: PT1H2M34S
}

private struct Statistics: Decodable {
    let viewCount: String?
}

private struct Thumbnails: Decodable {
    let defaultThumbnail: ThumbnailInfo?
    let medium: ThumbnailInfo?
    let high: ThumbnailInfo?

    enum CodingKeys: String, CodingKey {
        case defaultThumbnail = "default"
        case medium
        case high
    }
}

private struct ThumbnailInfo: Decodable {
    let url: String
    let width: Int?
    let height: Int?
}

private struct SearchListResponse: Decodable {
    let items: [SearchItem]
}

private struct SearchItem: Decodable {
    let id: SearchItemId
    let snippet: SearchSnippet
}

private struct SearchItemId: Decodable {
    let videoId: String?
}

private struct SearchSnippet: Decodable {
    let title: String
    let channelTitle: String
    let channelId: String
    let publishedAt: String
    let thumbnails: Thumbnails
}

// MARK: - Subscriptions API Response Models (T027)

/// Response from subscriptions.list API endpoint
private struct SubscriptionsListResponse: Decodable {
    let items: [SubscriptionItem]
    let nextPageToken: String?
    let pageInfo: PageInfo?
}

private struct SubscriptionItem: Decodable {
    let id: String
    let snippet: SubscriptionSnippet
}

private struct SubscriptionSnippet: Decodable {
    let title: String
    let resourceId: ResourceId
    let thumbnails: Thumbnails
}

private struct ResourceId: Decodable {
    let channelId: String
}

private struct PageInfo: Decodable {
    let totalResults: Int
    let resultsPerPage: Int
}

// MARK: - Playlist Items API Response Models (T028)

/// Response from playlistItems.list API endpoint
private struct PlaylistItemsResponse: Decodable {
    let items: [PlaylistItem]
    let nextPageToken: String?
    let pageInfo: PageInfo?
}

private struct PlaylistItem: Decodable {
    let id: String
    let snippet: PlaylistItemSnippet
    let contentDetails: PlaylistItemContentDetails?
}

private struct PlaylistItemSnippet: Decodable {
    let title: String
    let channelTitle: String
    let channelId: String
    let publishedAt: String
    let thumbnails: Thumbnails
    let resourceId: PlaylistResourceId
}

private struct PlaylistResourceId: Decodable {
    let videoId: String
}

private struct PlaylistItemContentDetails: Decodable {
    let videoId: String
    let videoPublishedAt: String?
}

// MARK: - Video Initialization from API Response

extension Video {
    fileprivate init(from item: VideoItem) {
        self.id = item.id
        self.title = item.snippet.title
        self.channelName = item.snippet.channelTitle
        self.channelId = item.snippet.channelId
        self.duration = item.contentDetails.map { Self.parseDuration($0.duration) }
        self.viewCount = item.statistics?.viewCount.flatMap { Int($0) }
        self.publishedAt = ISO8601DateFormatter().date(from: item.snippet.publishedAt)
        self.thumbnailURL = URL(string: item.snippet.thumbnails.medium?.url ?? item.snippet.thumbnails.defaultThumbnail?.url ?? "")
        self.isUnavailable = false
    }

    /// Parse ISO 8601 duration (PT1H2M34S) to seconds
    private static func parseDuration(_ iso8601: String) -> TimeInterval {
        var duration: TimeInterval = 0
        var current = iso8601.dropFirst(2) // Remove "PT"

        // Parse hours
        if let hIndex = current.firstIndex(of: "H") {
            let hours = Double(current[..<hIndex]) ?? 0
            duration += hours * 3600
            current = current[current.index(after: hIndex)...]
        }

        // Parse minutes
        if let mIndex = current.firstIndex(of: "M") {
            let minutes = Double(current[..<mIndex]) ?? 0
            duration += minutes * 60
            current = current[current.index(after: mIndex)...]
        }

        // Parse seconds
        if let sIndex = current.firstIndex(of: "S") {
            let seconds = Double(current[..<sIndex]) ?? 0
            duration += seconds
        }

        return duration
    }
}

// MARK: - Cache

private struct CachedVideo {
    let video: Video
    let timestamp: Date

    init(video: Video) {
        self.video = video
        self.timestamp = Date()
    }

    var isExpired: Bool {
        Date().timeIntervalSince(timestamp) > 3600 // 1 hour
    }
}

private struct CachedSubscriptionFeed {
    let feed: SubscriptionFeed
    let timestamp: Date

    init(feed: SubscriptionFeed) {
        self.feed = feed
        self.timestamp = Date()
    }

    var isExpired: Bool {
        Date().timeIntervalSince(timestamp) > 1800 // 30 minutes
    }
}

// MARK: - Errors

public enum YouTubeAPIError: LocalizedError {
    case noAPIKey
    case notAuthenticated
    case quotaExceeded
    case videoNotFound
    case videoUnavailable
    case channelNotFound
    case networkError(underlying: Error?)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No YouTube API key configured. Add one in Preferences."
        case .notAuthenticated:
            return "Not signed in. Please sign in to access this feature."
        case .quotaExceeded:
            return "YouTube API quota exceeded. Try again tomorrow."
        case .videoNotFound:
            return "Video not found."
        case .videoUnavailable:
            return "Video is unavailable (deleted, private, or region-blocked)."
        case .channelNotFound:
            return "Channel not found."
        case .networkError(let error):
            if let error = error {
                return "Network error: \(error.localizedDescription)"
            }
            return "Network error. Check your connection."
        case .invalidResponse:
            return "Invalid response from YouTube API."
        }
    }
}
