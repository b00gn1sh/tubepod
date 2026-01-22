import Foundation

// MARK: - Notification Names for Keyboard Shortcuts

public extension Notification.Name {
    /// Toggle play/pause on the video player
    static let togglePlayPause = Notification.Name("tubepod.togglePlayPause")

    /// Seek forward in the video
    static let seekForward = Notification.Name("tubepod.seekForward")

    /// Seek backward in the video
    static let seekBackward = Notification.Name("tubepod.seekBackward")

    /// Increase volume
    static let volumeUp = Notification.Name("tubepod.volumeUp")

    /// Decrease volume
    static let volumeDown = Notification.Name("tubepod.volumeDown")
}
