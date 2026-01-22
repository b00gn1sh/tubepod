import Foundation
import Combine

/// Protocol for video playback management.
@MainActor
public protocol PlaybackServiceProtocol {
    var state: PlaybackState { get }
    var currentVideo: Video? { get }
    var isPlaying: Bool { get }

    func play(video: Video)
    func pause()
    func resume()
    func seek(to time: TimeInterval)
    func seekRelative(by seconds: TimeInterval)
}

/// Service for managing video playback state and coordination with the player view.
@MainActor
public final class PlaybackService: ObservableObject, PlaybackServiceProtocol {
    public static let shared = PlaybackService()

    /// Current playback state
    @Published public private(set) var state = PlaybackState.idle

    /// Subject for sending playback commands to the WebView
    public let commandSubject = PassthroughSubject<PlaybackCommand, Never>()

    private init() {}

    // MARK: - PlaybackServiceProtocol

    /// Currently playing video
    public var currentVideo: Video? {
        state.currentVideo
    }

    /// Whether playback is active
    public var isPlaying: Bool {
        state.isPlaying
    }

    /// Start playing a video
    public func play(video: Video) {
        state = PlaybackState(
            currentVideo: video,
            isPlaying: true,
            currentTime: 0,
            duration: video.duration ?? 0,
            volume: state.volume,
            status: .loading
        )
        commandSubject.send(.load(video))
    }

    /// Pause playback
    public func pause() {
        guard state.currentVideo != nil else { return }
        state.isPlaying = false
        state.status = .paused
        commandSubject.send(.pause)
    }

    /// Resume playback
    public func resume() {
        guard state.currentVideo != nil else { return }
        state.isPlaying = true
        state.status = .playing
        commandSubject.send(.play)
    }

    /// Toggle play/pause
    public func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    /// Seek to absolute time
    public func seek(to time: TimeInterval) {
        guard state.currentVideo != nil else { return }
        let clampedTime = max(0, min(time, state.duration))
        state.currentTime = clampedTime
        commandSubject.send(.seek(clampedTime))
    }

    /// Seek relative to current position
    public func seekRelative(by seconds: TimeInterval) {
        seek(to: state.currentTime + seconds)
    }

    /// Stop playback entirely
    public func stop() {
        state = .idle
        commandSubject.send(.stop)
    }

    // MARK: - State Updates (from WebView)

    /// Update playback time (called from WebView progress updates)
    public func updateProgress(currentTime: TimeInterval, duration: TimeInterval) {
        guard state.currentVideo != nil else { return }
        state.currentTime = currentTime
        if duration > 0 {
            state.duration = duration
        }
    }

    /// Update playing state (called from WebView state changes)
    public func updatePlayingState(isPlaying: Bool) {
        guard state.currentVideo != nil else { return }
        state.isPlaying = isPlaying
        state.status = isPlaying ? .playing : .paused
    }

    /// Mark playback as ended
    public func markEnded() {
        guard state.currentVideo != nil else { return }
        state.isPlaying = false
        state.status = .ended
    }

    /// Mark playback as failed
    public func markFailed(error: String) {
        state.isPlaying = false
        state.status = .failed(error)
    }

    // MARK: - Volume

    /// Set volume level (0.0 to 1.0)
    public func setVolume(_ volume: Double) {
        state.volume = max(0, min(1, volume))
        commandSubject.send(.setVolume(state.volume))
    }

    /// Adjust volume by delta
    public func adjustVolume(by delta: Double) {
        setVolume(state.volume + delta)
    }
}

// MARK: - Playback Commands

/// Commands sent to the WebView player
public enum PlaybackCommand {
    case load(Video)
    case play
    case pause
    case seek(TimeInterval)
    case setVolume(Double)
    case stop
}
