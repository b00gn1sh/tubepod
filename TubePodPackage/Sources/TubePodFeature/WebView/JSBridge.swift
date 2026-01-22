import Foundation
import WebKit

/// JavaScript bridge for communication between Swift and injected JavaScript.
/// Based on contracts/js-bridge.md specification.
@MainActor
public final class JSBridge {
    /// Shared singleton instance
    public static let shared = JSBridge()

    private init() {}

    /// The message handler name used for JS → Swift communication
    public static let messageHandlerName = "tubepod"

    /// Creates a WKUserScript containing the TubePod JavaScript bridge.
    public func userScript() -> WKUserScript {
        return WKUserScript(
            source: bridgeJavaScript,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    // MARK: - Swift → JS Commands

    /// Toggle play/pause on the video player
    public func togglePlayPause(in webView: WKWebView) {
        webView.evaluateJavaScript("window.TubePod.togglePlayPause()") { _, error in
            if let error = error {
                print("TubePod JS error (togglePlayPause): \(error.localizedDescription)")
            }
        }
    }

    /// Seek the video by the specified number of seconds (positive = forward, negative = backward)
    public func seek(seconds: Double, in webView: WKWebView) {
        webView.evaluateJavaScript("window.TubePod.seek(\(seconds))") { _, error in
            if let error = error {
                print("TubePod JS error (seek): \(error.localizedDescription)")
            }
        }
    }

    /// Set the volume level (0.0 to 1.0)
    public func setVolume(_ level: Double, in webView: WKWebView) {
        let clampedLevel = max(0, min(1, level))
        webView.evaluateJavaScript("window.TubePod.setVolume(\(clampedLevel))") { _, error in
            if let error = error {
                print("TubePod JS error (setVolume): \(error.localizedDescription)")
            }
        }
    }

    /// Play the video
    public func play(in webView: WKWebView) {
        webView.evaluateJavaScript("window.TubePod.play()") { _, error in
            if let error = error {
                print("TubePod JS error (play): \(error.localizedDescription)")
            }
        }
    }

    /// Pause the video
    public func pause(in webView: WKWebView) {
        webView.evaluateJavaScript("window.TubePod.pause()") { _, error in
            if let error = error {
                print("TubePod JS error (pause): \(error.localizedDescription)")
            }
        }
    }

    // MARK: - JavaScript Source

    private var bridgeJavaScript: String {
        """
        (function() {
            // Prevent multiple injections
            if (window.TubePod) return;

            window.TubePod = {
                // Get current video state
                getCurrentVideo: function() {
                    var video = document.querySelector('video');
                    var titleEl = document.querySelector('h1.ytd-watch-metadata yt-formatted-string');
                    var channelEl = document.querySelector('#channel-name a');

                    return {
                        videoId: new URLSearchParams(window.location.search).get('v'),
                        title: titleEl ? titleEl.textContent : null,
                        channel: channelEl ? channelEl.textContent : null,
                        currentTime: video ? video.currentTime : 0,
                        duration: video ? video.duration : 0,
                        paused: video ? video.paused : true
                    };
                },

                // Playback controls
                play: function() {
                    var video = document.querySelector('video');
                    if (video) video.play();
                },

                pause: function() {
                    var video = document.querySelector('video');
                    if (video) video.pause();
                },

                togglePlayPause: function() {
                    var video = document.querySelector('video');
                    if (video) {
                        video.paused ? video.play() : video.pause();
                    }
                },

                seek: function(seconds) {
                    var video = document.querySelector('video');
                    if (video) {
                        video.currentTime = Math.max(0, Math.min(video.duration || 0, video.currentTime + seconds));
                    }
                },

                setVolume: function(level) {
                    var video = document.querySelector('video');
                    if (video) {
                        video.volume = Math.max(0, Math.min(1, level));
                    }
                },

                adjustVolume: function(delta) {
                    var video = document.querySelector('video');
                    if (video) {
                        video.volume = Math.max(0, Math.min(1, video.volume + delta));
                    }
                }
            };

            // Periodic state updates (every 1 second while on watch page)
            setInterval(function() {
                if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.tubepod) {
                    var info = window.TubePod.getCurrentVideo();
                    if (info.videoId) {
                        window.webkit.messageHandlers.tubepod.postMessage({
                            type: 'videoState',
                            data: info
                        });
                    }
                }
            }, 1000);

            // Navigation detection for SPA
            var lastUrl = location.href;
            new MutationObserver(function() {
                if (location.href !== lastUrl) {
                    lastUrl = location.href;
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.tubepod) {
                        window.webkit.messageHandlers.tubepod.postMessage({
                            type: 'navigation',
                            data: {
                                url: location.href,
                                pageType: detectPageType(location.href)
                            }
                        });
                    }
                }
            }).observe(document.body, { childList: true, subtree: true });

            function detectPageType(url) {
                if (url.includes('/watch')) return 'watch';
                if (url.includes('/feed/subscriptions')) return 'subscriptions';
                if (url.includes('/feed/history')) return 'history';
                if (url.includes('/results')) return 'search';
                if (url.includes('/@') || url.includes('/channel/')) return 'channel';
                if (url === 'https://www.youtube.com/' || url === 'https://www.youtube.com') return 'home';
                return 'other';
            }

            console.log('TubePod JS Bridge initialized');
        })();
        """
    }
}

// MARK: - Message Types

/// Types of messages received from JavaScript
public enum JSBridgeMessageType: String {
    case videoState
    case videoClick
    case navigation
    case error
}

/// Video state data from JavaScript
public struct JSVideoState {
    public let videoId: String?
    public let title: String?
    public let channel: String?
    public let currentTime: TimeInterval
    public let duration: TimeInterval
    public let paused: Bool

    public init?(from dictionary: [String: Any]) {
        self.videoId = dictionary["videoId"] as? String
        self.title = dictionary["title"] as? String
        self.channel = dictionary["channel"] as? String
        self.currentTime = dictionary["currentTime"] as? TimeInterval ?? 0
        self.duration = dictionary["duration"] as? TimeInterval ?? 0
        self.paused = dictionary["paused"] as? Bool ?? true
    }
}

/// Navigation data from JavaScript
public struct JSNavigationData {
    public let url: String
    public let pageType: String

    public init?(from dictionary: [String: Any]) {
        guard let url = dictionary["url"] as? String,
              let pageType = dictionary["pageType"] as? String else {
            return nil
        }
        self.url = url
        self.pageType = pageType
    }
}
