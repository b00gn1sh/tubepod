import Foundation

/// A YouTube channel subscription representing a channel the user follows.
/// Used to build the subscription feed by fetching recent videos from each subscribed channel.
public struct Subscription: Identifiable, Equatable, Hashable, Codable, Sendable {
    /// Subscription resource ID (from subscriptions.list API)
    public let id: String

    /// Channel ID (starts with "UC", 24 characters)
    public let channelId: String

    /// Channel display name
    public let channelName: String

    /// Channel avatar/thumbnail URL
    public let thumbnailURL: URL?

    /// When the user subscribed to this channel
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

    /// Uploads playlist ID derived from channel ID.
    /// YouTube channel IDs starting with "UC" can be converted to uploads playlist IDs
    /// by replacing "UC" with "UU". This avoids an extra API call to channels.list.
    public var uploadsPlaylistId: String {
        channelId.replacingOccurrences(of: "UC", with: "UU")
    }

    /// YouTube channel URL
    public var channelURL: URL {
        URL(string: "https://www.youtube.com/channel/\(channelId)")!
    }
}
