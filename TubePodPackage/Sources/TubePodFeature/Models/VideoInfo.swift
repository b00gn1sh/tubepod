import Foundation

/// Metadata for the currently playing video, extracted via JS bridge.
public struct VideoInfo: Equatable {
    /// YouTube video ID (11 characters)
    public let videoId: String

    /// Video title from DOM
    public var title: String?

    /// Channel name from DOM
    public var channelName: String?

    /// Current playback position in seconds
    public var currentTime: TimeInterval

    /// Total video duration in seconds
    public var duration: TimeInterval

    /// Whether playback is paused
    public var isPaused: Bool

    public init(
        videoId: String,
        title: String? = nil,
        channelName: String? = nil,
        currentTime: TimeInterval = 0,
        duration: TimeInterval = 0,
        isPaused: Bool = true
    ) {
        self.videoId = videoId
        self.title = title
        self.channelName = channelName
        self.currentTime = currentTime
        self.duration = duration
        self.isPaused = isPaused
    }
}
