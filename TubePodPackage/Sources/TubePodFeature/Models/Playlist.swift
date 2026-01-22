import Foundation

/// Represents a YouTube playlist (user-created or system).
public struct Playlist: Identifiable, Equatable, Hashable, Codable, Sendable {
    /// YouTube playlist ID
    public let id: String

    /// Playlist title
    public let title: String

    /// Number of videos in the playlist
    public let itemCount: Int

    /// Playlist thumbnail URL
    public let thumbnailURL: URL?

    /// True for Watch Later, Liked Videos (system playlists)
    public let isSystemPlaylist: Bool

    public init(
        id: String,
        title: String,
        itemCount: Int,
        thumbnailURL: URL? = nil,
        isSystemPlaylist: Bool = false
    ) {
        self.id = id
        self.title = title
        self.itemCount = itemCount
        self.thumbnailURL = thumbnailURL
        self.isSystemPlaylist = isSystemPlaylist
    }

    /// Formatted item count (e.g., "25 videos")
    public var formattedItemCount: String {
        itemCount == 1 ? "1 video" : "\(itemCount) videos"
    }
}

// MARK: - System Playlist IDs

extension Playlist {
    /// Watch Later playlist ID
    public static let watchLaterID = "WL"

    /// Liked Videos playlist ID
    public static let likedVideosID = "LL"

    /// Local History playlist ID (TubePod-specific, not from YouTube)
    public static let localHistoryID = "HL"
}
