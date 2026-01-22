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
    public func fetchTrendingVideos(maxResults: Int = 25) async throws -> [Video] {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            throw YouTubeAPIError.noAPIKey
        }

        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videos")!
        components.queryItems = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,statistics"),
            URLQueryItem(name: "chart", value: "mostPopular"),
            URLQueryItem(name: "regionCode", value: "US"),
            URLQueryItem(name: "maxResults", value: String(maxResults)),
            URLQueryItem(name: "key", value: apiKey)
        ]

        let (data, response) = try await session.data(from: components.url!)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw YouTubeAPIError.networkError(underlying: nil)
        }

        let result = try JSONDecoder().decode(VideoListResponse.self, from: data)
        return result.items.map { Video(from: $0) }
    }

    // MARK: - Cache Management

    public func clearCache() {
        cache.removeAll()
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
