import Foundation

/// Aggregated subscription feed containing videos from all subscribed channels.
/// Includes metadata for cache management and refresh status.
public struct SubscriptionFeed: Equatable, Sendable {
    /// List of videos from subscribed channels, sorted by publish date (newest first)
    public let videos: [Video]

    /// List of subscriptions used to build this feed
    public let subscriptions: [Subscription]

    /// When this feed was last successfully refreshed
    public let lastRefreshed: Date

    /// Whether the feed is currently being refreshed
    public var isRefreshing: Bool

    /// Error message if last refresh failed
    public var errorMessage: String?

    public init(
        videos: [Video] = [],
        subscriptions: [Subscription] = [],
        lastRefreshed: Date = Date(),
        isRefreshing: Bool = false,
        errorMessage: String? = nil
    ) {
        self.videos = videos
        self.subscriptions = subscriptions
        self.lastRefreshed = lastRefreshed
        self.isRefreshing = isRefreshing
        self.errorMessage = errorMessage
    }

    /// Empty feed placeholder
    public static let empty = SubscriptionFeed()

    /// Time interval since the feed was last refreshed
    public var timeSinceRefresh: TimeInterval {
        Date().timeIntervalSince(lastRefreshed)
    }

    /// Whether the feed cache has expired (30 minutes)
    public var isCacheExpired: Bool {
        timeSinceRefresh > 1800 // 30 minutes
    }

    /// Human-readable relative time since last refresh (e.g., "5 min ago")
    public var lastRefreshedFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastRefreshed, relativeTo: Date())
    }

    /// Whether the feed has any content
    public var hasVideos: Bool {
        !videos.isEmpty
    }

    /// Whether the user has any subscriptions
    public var hasSubscriptions: Bool {
        !subscriptions.isEmpty
    }
}
