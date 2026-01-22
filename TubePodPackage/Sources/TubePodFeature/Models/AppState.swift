import Foundation
import SwiftUI
import Combine

/// Central observable state for the application, shared across views.
@MainActor
public final class AppState: ObservableObject {
    /// Currently loaded YouTube URL
    @Published public var currentURL: URL?

    /// Whether video is currently playing
    @Published public var isPlaying: Bool = false

    /// Metadata for current video (if watching)
    @Published public var currentVideoInfo: VideoInfo?

    /// User's light/dark preference
    @Published public var appearanceMode: AppearanceMode {
        didSet {
            PreferencesManager.shared.saveAppearanceMode(appearanceMode)
        }
    }

    /// Main window state
    @Published public var mainWindowConfig: WindowConfig {
        didSet {
            PreferencesManager.shared.saveMainWindowConfig(mainWindowConfig)
        }
    }

    /// Mini-player state (nil if closed)
    @Published public var miniPlayerConfig: WindowConfig? {
        didSet {
            if let config = miniPlayerConfig {
                PreferencesManager.shared.saveMiniPlayerConfig(config)
            }
        }
    }

    // MARK: - Feed State (T010, T037 - YouTube Login)

    /// Currently selected feed type (Trending or Subscriptions)
    @Published public var selectedFeedType: FeedType = .trending {
        didSet {
            UserDefaults.standard.set(selectedFeedType.rawValue, forKey: "TubePod_SelectedFeedType")
        }
    }

    /// Aggregated subscription feed (videos from subscribed channels)
    @Published public var subscriptionFeed: SubscriptionFeed = .empty

    /// Trending videos feed
    @Published public var trendingVideos: [Video] = []

    /// Whether trending feed is currently loading
    @Published public var isTrendingLoading: Bool = false

    /// Error message for feed loading failures
    @Published public var feedErrorMessage: String?

    /// Shared singleton instance
    public static let shared = AppState()

    private init() {
        self.appearanceMode = PreferencesManager.shared.loadAppearanceMode()
        self.mainWindowConfig = PreferencesManager.shared.loadMainWindowConfig()
        self.miniPlayerConfig = PreferencesManager.shared.loadMiniPlayerConfig()
        self.currentURL = URL(string: "https://www.youtube.com")

        // Restore selected feed type
        if let savedFeed = UserDefaults.standard.string(forKey: "TubePod_SelectedFeedType"),
           let feedType = FeedType(rawValue: savedFeed) {
            self.selectedFeedType = feedType
        }
    }

    // MARK: - Navigation

    /// Navigate to a YouTube URL
    public func navigate(to url: URL) {
        guard let host = url.host, host.contains("youtube.com") else { return }
        currentURL = url
    }

    /// Navigate to YouTube home
    public func navigateToHome() {
        currentURL = URL(string: "https://www.youtube.com")
    }

    /// Navigate to subscriptions
    public func navigateToSubscriptions() {
        currentURL = URL(string: "https://www.youtube.com/feed/subscriptions")
    }

    /// Navigate to history
    public func navigateToHistory() {
        currentURL = URL(string: "https://www.youtube.com/feed/history")
    }

    // MARK: - Video State

    /// Update video info from JS bridge message
    public func updateVideoInfo(
        videoId: String?,
        title: String?,
        channelName: String?,
        currentTime: TimeInterval,
        duration: TimeInterval,
        isPaused: Bool
    ) {
        if let videoId = videoId {
            var info = currentVideoInfo ?? VideoInfo(videoId: videoId)
            if info.videoId == videoId {
                info.title = title
                info.channelName = channelName
                info.currentTime = currentTime
                info.duration = duration
                info.isPaused = isPaused
                currentVideoInfo = info
            } else {
                currentVideoInfo = VideoInfo(
                    videoId: videoId,
                    title: title,
                    channelName: channelName,
                    currentTime: currentTime,
                    duration: duration,
                    isPaused: isPaused
                )
            }
            isPlaying = !isPaused
        } else {
            currentVideoInfo = nil
            isPlaying = false
        }
    }

    /// Clear video info when navigating away from watch page
    public func clearVideoInfo() {
        currentVideoInfo = nil
        isPlaying = false
    }

    // MARK: - Mini Player

    /// Toggle mini-player visibility
    public func toggleMiniPlayer() {
        if miniPlayerConfig == nil {
            miniPlayerConfig = .defaultMiniPlayer
        }
        miniPlayerConfig?.isVisible.toggle()
    }

    /// Toggle mini-player floating mode
    public func toggleMiniPlayerFloating() {
        miniPlayerConfig?.isFloating.toggle()
    }
}
