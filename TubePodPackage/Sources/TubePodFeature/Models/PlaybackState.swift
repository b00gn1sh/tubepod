import Foundation

/// Represents the current video playback state.
public struct PlaybackState: Equatable, Sendable {
    /// Currently playing video (nil if nothing playing)
    public var currentVideo: Video?

    /// Whether playback is active (not paused)
    public var isPlaying: Bool

    /// Current playback position in seconds
    public var currentTime: TimeInterval

    /// Total video duration in seconds
    public var duration: TimeInterval

    /// Volume level (0.0 to 1.0)
    public var volume: Double

    /// Current playback status
    public var status: PlaybackStatus

    public init(
        currentVideo: Video? = nil,
        isPlaying: Bool = false,
        currentTime: TimeInterval = 0,
        duration: TimeInterval = 0,
        volume: Double = 1.0,
        status: PlaybackStatus = .idle
    ) {
        self.currentVideo = currentVideo
        self.isPlaying = isPlaying
        self.currentTime = currentTime
        self.duration = duration
        self.volume = volume
        self.status = status
    }

    /// Progress as a fraction (0.0 to 1.0)
    public var progress: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    /// Formatted current time (e.g., "1:23" or "1:02:34")
    public var formattedCurrentTime: String {
        formatTime(currentTime)
    }

    /// Formatted duration (e.g., "12:34" or "1:02:34")
    public var formattedDuration: String {
        formatTime(duration)
    }

    /// Formatted progress string (e.g., "1:23 / 12:34")
    public var formattedProgress: String {
        "\(formattedCurrentTime) / \(formattedDuration)"
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    /// Idle state (nothing playing)
    public static let idle = PlaybackState()
}

/// Status of video playback
public enum PlaybackStatus: Equatable, Sendable {
    case idle
    case loading
    case playing
    case paused
    case ended
    case failed(String)
}
