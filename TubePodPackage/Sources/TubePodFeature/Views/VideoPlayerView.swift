import SwiftUI
import WebKit
import Combine

/// Video player view that embeds YouTube videos using the official iframe embed.
/// ToS compliant: uses youtube-nocookie.com with controls visible.
/// Supports keyboard shortcuts: Space (play/pause), Left/Right arrows (seek 10s).
public struct VideoPlayerView: View {
    let video: Video?
    @ObservedObject var playbackService = PlaybackService.shared

    @State private var isLoading = true
    @State private var showControls = true
    @State private var hideControlsTask: Task<Void, Never>?
    @State private var isHovering = false

    @FocusState private var isFocused: Bool

    /// Idle timeout before hiding controls (3 seconds per spec)
    private let controlsTimeout: TimeInterval = 3.0

    public init(video: Video?) {
        self.video = video
    }

    public var body: some View {
        Group {
            if let video = video {
                ZStack {
                    YouTubeEmbedView(
                        videoId: video.id,
                        isLoading: $isLoading,
                        playbackService: playbackService
                    )

                    if isLoading {
                        loadingOverlay
                    }

                    // Controls overlay (fades after inactivity)
                    if showControls && !isLoading {
                        controlsOverlay
                            .transition(.opacity)
                    }
                }
                .onHover { hovering in
                    isHovering = hovering
                    if hovering {
                        showControlsTemporarily()
                    }
                }
                .onContinuousHover { phase in
                    switch phase {
                    case .active:
                        showControlsTemporarily()
                    case .ended:
                        break
                    }
                }
            } else {
                emptyState
            }
        }
        .background(Color.black)
        .focusable()
        .focused($isFocused)
        .onKeyPress(.space) {
            playbackService.togglePlayPause()
            showControlsTemporarily()
            return .handled
        }
        .onKeyPress(.leftArrow) {
            playbackService.seekRelative(by: -10)
            showControlsTemporarily()
            return .handled
        }
        .onKeyPress(.rightArrow) {
            playbackService.seekRelative(by: 10)
            showControlsTemporarily()
            return .handled
        }
        .onAppear {
            isFocused = true
            if video != nil {
                showControlsTemporarily()
            }
        }
        .onChange(of: video) { oldVideo, newVideo in
            if let video = newVideo, video.id != oldVideo?.id {
                playbackService.play(video: video)
                showControlsTemporarily()
            }
        }
    }

    // MARK: - Controls Overlay

    private var controlsOverlay: some View {
        VStack {
            Spacer()

            // Bottom gradient with playback info
            HStack(spacing: 16) {
                // Play/pause indicator
                Image(systemName: playbackService.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)

                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Track
                        Rectangle()
                            .fill(Color.white.opacity(0.3))
                            .frame(height: 4)
                            .cornerRadius(2)

                        // Progress fill
                        Rectangle()
                            .fill(iPodColors.selectionBlue)
                            .frame(width: geometry.size.width * playbackService.state.progress, height: 4)
                            .cornerRadius(2)
                    }
                }
                .frame(height: 4)

                // Time display
                Text(playbackService.state.formattedProgress)
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0), .black.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }

    // MARK: - Loading and Empty States

    private var loadingOverlay: some View {
        ZStack {
            Color.black
            ProgressView()
                .scaleEffect(1.2)
                .tint(.white)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "play.circle")
                .font(.system(size: 48))
                .foregroundStyle(Color.white.opacity(0.4))

            Text("Select a video to play")
                .font(.system(size: 15))
                .foregroundStyle(Color.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }

    // MARK: - Controls Visibility

    private func showControlsTemporarily() {
        // Cancel any pending hide task
        hideControlsTask?.cancel()

        // Show controls
        withAnimation(.easeInOut(duration: 0.2)) {
            showControls = true
        }

        // Schedule hiding after timeout
        hideControlsTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(controlsTimeout * 1_000_000_000))
            guard !Task.isCancelled else { return }
            if !isHovering {
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showControls = false
                    }
                }
            }
        }
    }
}

// MARK: - YouTube Embed WebView

/// WKWebView wrapper that loads YouTube embed iframe with JS API communication.
struct YouTubeEmbedView: NSViewRepresentable {
    let videoId: String
    @Binding var isLoading: Bool
    let playbackService: PlaybackService

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        // Allow autoplay and fullscreen
        configuration.preferences.isElementFullscreenEnabled = true

        // macOS-specific media settings
        configuration.mediaTypesRequiringUserActionForPlayback = []

        // Add JS message handlers
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "playbackState")
        configuration.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false

        // Enable inspector in debug
        #if DEBUG
        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }
        #endif

        // Set custom user agent
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

        // Store webview reference for commands
        context.coordinator.webView = webView

        // Load the video
        loadVideo(in: webView)

        // Subscribe to playback commands
        context.coordinator.subscribeToCommands()

        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        // Check if video ID changed
        if context.coordinator.currentVideoId != videoId {
            context.coordinator.currentVideoId = videoId
            loadVideo(in: webView)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func loadVideo(in webView: WKWebView) {
        DispatchQueue.main.async {
            isLoading = true
        }

        // Create HTML page with YouTube IFrame API
        let html = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <style>
                * { margin: 0; padding: 0; box-sizing: border-box; }
                html, body { width: 100%; height: 100%; overflow: hidden; background: #000; }
                #player { position: absolute; top: 0; left: 0; width: 100%; height: 100%; }
            </style>
        </head>
        <body>
            <div id="player"></div>
            <script>
                var player;
                var tag = document.createElement('script');
                tag.src = "https://www.youtube.com/iframe_api";
                var firstScriptTag = document.getElementsByTagName('script')[0];
                firstScriptTag.parentNode.insertBefore(tag, firstScriptTag);

                function onYouTubeIframeAPIReady() {
                    player = new YT.Player('player', {
                        videoId: '\(videoId)',
                        playerVars: {
                            'autoplay': 1,
                            'playsinline': 1,
                            'controls': 1,
                            'modestbranding': 1,
                            'rel': 0,
                            'enablejsapi': 1,
                            'origin': 'https://www.youtube-nocookie.com'
                        },
                        events: {
                            'onReady': onPlayerReady,
                            'onStateChange': onPlayerStateChange
                        }
                    });
                }

                function onPlayerReady(event) {
                    event.target.playVideo();
                    startProgressUpdates();
                }

                function onPlayerStateChange(event) {
                    var state = event.data;
                    var isPlaying = (state === YT.PlayerState.PLAYING);
                    var isEnded = (state === YT.PlayerState.ENDED);

                    window.webkit.messageHandlers.playbackState.postMessage({
                        type: 'stateChange',
                        isPlaying: isPlaying,
                        isEnded: isEnded,
                        currentTime: player.getCurrentTime(),
                        duration: player.getDuration()
                    });
                }

                function startProgressUpdates() {
                    setInterval(function() {
                        if (player && player.getCurrentTime) {
                            window.webkit.messageHandlers.playbackState.postMessage({
                                type: 'progress',
                                currentTime: player.getCurrentTime(),
                                duration: player.getDuration()
                            });
                        }
                    }, 1000);
                }

                // Command handlers called from Swift
                function seekTo(seconds) {
                    if (player && player.seekTo) {
                        player.seekTo(seconds, true);
                    }
                }

                function playVideo() {
                    if (player && player.playVideo) {
                        player.playVideo();
                    }
                }

                function pauseVideo() {
                    if (player && player.pauseVideo) {
                        player.pauseVideo();
                    }
                }

                function setVolume(volume) {
                    if (player && player.setVolume) {
                        player.setVolume(volume * 100);
                    }
                }
            </script>
        </body>
        </html>
        """

        webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube-nocookie.com"))
    }

    private func buildEmbedURL() -> String {
        var components = URLComponents(string: "https://www.youtube-nocookie.com/embed/\(videoId)")!
        components.queryItems = [
            URLQueryItem(name: "autoplay", value: "1"),
            URLQueryItem(name: "playsinline", value: "1"),
            URLQueryItem(name: "controls", value: "1"),
            URLQueryItem(name: "modestbranding", value: "1"),
            URLQueryItem(name: "rel", value: "0"),
            URLQueryItem(name: "enablejsapi", value: "1"),
            URLQueryItem(name: "origin", value: "https://www.youtube-nocookie.com")
        ]
        return components.url?.absoluteString ?? ""
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: YouTubeEmbedView
        var currentVideoId: String
        weak var webView: WKWebView?
        private var commandSubscription: AnyCancellable?

        init(_ parent: YouTubeEmbedView) {
            self.parent = parent
            self.currentVideoId = parent.videoId
        }

        func subscribeToCommands() {
            commandSubscription = parent.playbackService.commandSubject
                .receive(on: DispatchQueue.main)
                .sink { [weak self] command in
                    self?.handleCommand(command)
                }
        }

        private func handleCommand(_ command: PlaybackCommand) {
            guard let webView = webView else { return }

            switch command {
            case .play:
                webView.evaluateJavaScript("playVideo()")
            case .pause:
                webView.evaluateJavaScript("pauseVideo()")
            case .seek(let time):
                webView.evaluateJavaScript("seekTo(\(time))")
            case .setVolume(let volume):
                webView.evaluateJavaScript("setVolume(\(volume))")
            case .load:
                // Handled by updateNSView
                break
            case .stop:
                webView.evaluateJavaScript("pauseVideo()")
            }
        }

        // MARK: - WKScriptMessageHandler

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "playbackState",
                  let body = message.body as? [String: Any],
                  let type = body["type"] as? String else {
                return
            }

            Task { @MainActor in
                switch type {
                case "stateChange":
                    let isPlaying = body["isPlaying"] as? Bool ?? false
                    let isEnded = body["isEnded"] as? Bool ?? false
                    let currentTime = body["currentTime"] as? Double ?? 0
                    let duration = body["duration"] as? Double ?? 0

                    if isEnded {
                        parent.playbackService.markEnded()
                    } else {
                        parent.playbackService.updatePlayingState(isPlaying: isPlaying)
                    }
                    parent.playbackService.updateProgress(currentTime: currentTime, duration: duration)

                case "progress":
                    let currentTime = body["currentTime"] as? Double ?? 0
                    let duration = body["duration"] as? Double ?? 0
                    parent.playbackService.updateProgress(currentTime: currentTime, duration: duration)

                default:
                    break
                }
            }
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url,
                  let host = url.host else {
                return .allow
            }

            let allowedDomains = [
                "youtube.com",
                "www.youtube.com",
                "youtube-nocookie.com",
                "www.youtube-nocookie.com",
                "googlevideo.com"
            ]

            if allowedDomains.contains(where: { host.hasSuffix($0) }) {
                return .allow
            }

            return .cancel
        }
    }
}

// MARK: - Preview

#Preview("With Video") {
    VideoPlayerView(
        video: Video(
            id: "dQw4w9WgXcQ",
            title: "Rick Astley - Never Gonna Give You Up",
            channelName: "Rick Astley",
            channelId: nil,
            duration: 213,
            viewCount: 1_500_000_000,
            publishedAt: nil,
            thumbnailURL: nil
        )
    )
    .frame(width: 640, height: 360)
}

#Preview("Empty") {
    VideoPlayerView(video: nil)
        .frame(width: 640, height: 360)
}
