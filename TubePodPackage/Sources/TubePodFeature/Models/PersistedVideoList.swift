import Foundation

/// Persisted video list with watch history for local storage.
public struct PersistedVideoList: Codable, Equatable, Sendable {
    /// Schema version for migrations
    public var version: Int

    /// Persisted videos
    public var videos: [Video]

    /// Local watch history entries
    public var localHistory: [HistoryEntry]

    /// Last modification timestamp
    public var lastUpdated: Date

    public init(
        version: Int = 1,
        videos: [Video] = [],
        localHistory: [HistoryEntry] = [],
        lastUpdated: Date = Date()
    ) {
        self.version = version
        self.videos = videos
        self.localHistory = localHistory
        self.lastUpdated = lastUpdated
    }

    // MARK: - Constraints

    /// Maximum number of videos to store
    public static let maxVideos = 200

    /// Maximum number of history entries to store
    public static let maxHistoryEntries = 100

    // MARK: - Operations

    /// Add a video, enforcing the maximum limit with FIFO eviction
    public mutating func addVideo(_ video: Video) {
        // Remove if already exists (to move to end)
        videos.removeAll { $0.id == video.id }

        // Add to end
        videos.append(video)

        // Evict oldest if over limit
        if videos.count > Self.maxVideos {
            videos.removeFirst(videos.count - Self.maxVideos)
        }

        lastUpdated = Date()
    }

    /// Remove a video by ID
    public mutating func removeVideo(id: String) {
        videos.removeAll { $0.id == id }
        lastUpdated = Date()
    }

    /// Add a history entry, enforcing the maximum limit with FIFO eviction
    public mutating func addHistoryEntry(_ entry: HistoryEntry) {
        // Remove existing entry for this video if present
        localHistory.removeAll { $0.videoId == entry.videoId }

        // Add new entry
        localHistory.append(entry)

        // Evict oldest if over limit
        if localHistory.count > Self.maxHistoryEntries {
            localHistory.removeFirst(localHistory.count - Self.maxHistoryEntries)
        }

        lastUpdated = Date()
    }

    /// Clear all history entries
    public mutating func clearHistory() {
        localHistory.removeAll()
        lastUpdated = Date()
    }

    /// Get video by ID
    public func video(withId id: String) -> Video? {
        videos.first { $0.id == id }
    }

    /// Get recent history entries, sorted by most recent first
    public var recentHistory: [HistoryEntry] {
        localHistory.sorted { $0.watchedAt > $1.watchedAt }
    }

    /// Empty list for initialization
    public static let empty = PersistedVideoList()
}

/// A single watch history entry
public struct HistoryEntry: Codable, Equatable, Identifiable, Sendable {
    public var id: String { videoId }

    /// Reference to the video ID
    public let videoId: String

    /// When the video was watched
    public let watchedAt: Date

    /// How long the user watched (in seconds)
    public let watchedDuration: TimeInterval

    public init(
        videoId: String,
        watchedAt: Date = Date(),
        watchedDuration: TimeInterval
    ) {
        self.videoId = videoId
        self.watchedAt = watchedAt
        self.watchedDuration = watchedDuration
    }

    /// Formatted watched duration (e.g., "5:23")
    public var formattedWatchedDuration: String {
        let minutes = Int(watchedDuration) / 60
        let seconds = Int(watchedDuration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Relative time string (e.g., "2 hours ago", "Yesterday")
    public var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: watchedAt, relativeTo: Date())
    }
}
