import Foundation

/// Represents a YouTube channel.
public struct Channel: Identifiable, Equatable, Hashable, Codable, Sendable {
    /// YouTube channel ID (starts with "UC", 24 characters)
    public let id: String

    /// Channel display name
    public let name: String

    /// Channel avatar URL
    public let thumbnailURL: URL?

    /// Subscriber count (may be hidden by channel owner)
    public let subscriberCount: Int?

    /// Total video count
    public let videoCount: Int?

    public init(
        id: String,
        name: String,
        thumbnailURL: URL? = nil,
        subscriberCount: Int? = nil,
        videoCount: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.thumbnailURL = thumbnailURL
        self.subscriberCount = subscriberCount
        self.videoCount = videoCount
    }

    /// Formatted subscriber count (e.g., "1.2M subscribers")
    public var formattedSubscriberCount: String? {
        guard let count = subscriberCount else { return nil }
        if count >= 1_000_000 {
            return String(format: "%.1fM subscribers", Double(count) / 1_000_000)
        } else if count >= 1_000 {
            return String(format: "%.1fK subscribers", Double(count) / 1_000)
        } else {
            return "\(count) subscribers"
        }
    }

    /// YouTube channel URL
    public var channelURL: URL {
        URL(string: "https://www.youtube.com/channel/\(id)")!
    }
}
