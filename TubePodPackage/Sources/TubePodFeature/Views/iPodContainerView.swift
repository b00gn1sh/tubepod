import SwiftUI

/// The main iPod-shaped container - a clean list that IS the window.
/// Double-click or Enter to play a video in a separate floating player.
public struct iPodContainerView: View {
    @StateObject private var viewModel = VideoListViewModel()
    @ObservedObject private var playbackService = PlaybackService.shared
    @ObservedObject private var authService = AuthService.shared
    @ObservedObject private var appState = AppState.shared

    /// Currently highlighted video in the list
    @State private var selectedVideo: Video?
    /// Whether the floating video player is active
    @State private var isVideoPlaying = false
    /// Current window mode for dynamic sizing
    @State private var currentMode: WindowMode = .list
    /// Whether subscription feed is currently loading
    @State private var isLoadingSubscriptions = false

    /// Timer for periodic trending refresh (T052)
    @State private var trendingRefreshTimer: Timer?

    /// Trending refresh interval: 15 minutes
    private let trendingRefreshInterval: TimeInterval = 15 * 60

    public init() {}

    public var body: some View {
        ZStack {
            if isVideoPlaying, let video = selectedVideo {
                // Video player mode - fills the window
                floatingVideoPlayer(video: video)
            } else {
                // List mode - this IS the window content
                contentListArea
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(iPodColors.background)
        .onAppear {
            loadInitialFeed()
            startTrendingRefreshTimer()
        }
        .onDisappear {
            stopTrendingRefreshTimer()
        }
        .onChange(of: appState.selectedFeedType) { _, newFeed in
            handleFeedChange(to: newFeed)
        }
        .onChange(of: authService.authState) { _, newState in
            handleAuthStateChange(newState)
        }
    }

    // MARK: - Feed Loading

    private func loadInitialFeed() {
        Task {
            await loadTrendingVideos()
        }
    }

    private func loadTrendingVideos() async {
        appState.isTrendingLoading = true
        appState.feedErrorMessage = nil

        do {
            let videos = try await YouTubeAPIService.shared.fetchTrendingVideos(maxResults: 100)
            appState.trendingVideos = videos
            viewModel.setVideos(videos)
        } catch {
            appState.feedErrorMessage = error.localizedDescription
            // Fall back to sample videos if API fails
            viewModel.loadSampleVideos()
        }

        appState.isTrendingLoading = false
    }

    private func loadSubscriptionFeed() async {
        guard authService.authState.isSignedIn else {
            return
        }

        isLoadingSubscriptions = true
        appState.subscriptionFeed = SubscriptionFeed(
            videos: appState.subscriptionFeed.videos,
            subscriptions: appState.subscriptionFeed.subscriptions,
            lastRefreshed: appState.subscriptionFeed.lastRefreshed,
            isRefreshing: true,
            errorMessage: nil
        )

        do {
            let accessToken = try await authService.getValidAccessToken()
            let subscriptions = try await YouTubeAPIService.shared.fetchSubscriptions(accessToken: accessToken)

            if subscriptions.isEmpty {
                appState.subscriptionFeed = SubscriptionFeed(
                    videos: [],
                    subscriptions: [],
                    lastRefreshed: Date(),
                    isRefreshing: false,
                    errorMessage: nil
                )
            } else {
                let feed = try await YouTubeAPIService.shared.fetchSubscriptionFeedCached(
                    subscriptions: subscriptions,
                    accessToken: accessToken
                )
                appState.subscriptionFeed = feed
            }
        } catch {
            appState.subscriptionFeed = SubscriptionFeed(
                videos: appState.subscriptionFeed.videos,
                subscriptions: appState.subscriptionFeed.subscriptions,
                lastRefreshed: appState.subscriptionFeed.lastRefreshed,
                isRefreshing: false,
                errorMessage: error.localizedDescription
            )
        }

        isLoadingSubscriptions = false
    }

    private func handleFeedChange(to newFeed: FeedType) {
        switch newFeed {
        case .trending:
            viewModel.setVideos(appState.trendingVideos)
        case .subscriptions:
            if appState.subscriptionFeed.hasVideos {
                viewModel.setVideos(appState.subscriptionFeed.videos)
            } else if authService.authState.isSignedIn {
                Task {
                    await loadSubscriptionFeed()
                    if appState.subscriptionFeed.hasVideos {
                        viewModel.setVideos(appState.subscriptionFeed.videos)
                    }
                }
            }
        }
        selectedVideo = nil
    }

    private func handleAuthStateChange(_ newState: AuthState) {
        // If user signs out while viewing subscriptions, switch to trending
        if !newState.isSignedIn && appState.selectedFeedType == .subscriptions {
            appState.selectedFeedType = .trending
        }
    }

    // MARK: - Periodic Refresh (T052)

    private func startTrendingRefreshTimer() {
        stopTrendingRefreshTimer()
        trendingRefreshTimer = Timer.scheduledTimer(
            withTimeInterval: trendingRefreshInterval,
            repeats: true
        ) { _ in
            Task { @MainActor in
                // Only refresh if currently viewing trending
                guard AppState.shared.selectedFeedType == .trending else { return }
                do {
                    let videos = try await YouTubeAPIService.shared.fetchTrendingVideos(maxResults: 100)
                    AppState.shared.trendingVideos = videos
                } catch {
                    // Silent failure for background refresh
                    print("Background trending refresh failed: \(error)")
                }
            }
        }
    }

    private func stopTrendingRefreshTimer() {
        trendingRefreshTimer?.invalidate()
        trendingRefreshTimer = nil
    }

    private func launchVideoPlayer(video: Video) {
        playbackService.play(video: video)

        // Update mode FIRST so SwiftUI allows the larger frame
        currentMode = .video
        isVideoPlaying = true

        // Then trigger window morph animation
        AppDelegate.shared?.morphToVideo(completion: nil)
    }

    private func returnToList() {
        // Update mode FIRST so SwiftUI allows the smaller frame
        currentMode = .list
        isVideoPlaying = false

        // Then trigger window morph animation
        AppDelegate.shared?.morphToList(completion: nil)
    }

    // MARK: - Content List Area

    private var contentListArea: some View {
        VStack(spacing: 0) {
            // Title bar with YouTube account button
            HStack(alignment: .center, spacing: 8) {
                Text("Videos")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(iPodColors.primaryText)

                Spacer()

                Text("\(viewModel.videos.count)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(iPodColors.secondaryText)

                // YouTube account button (T022)
                YouTubeAccountButton(authService: authService)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            // Feed segment control (T036)
            FeedSegmentControl(
                selectedFeed: $appState.selectedFeedType,
                isSignedIn: authService.authState.isSignedIn
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            // Divider
            Rectangle()
                .fill(iPodColors.divider)
                .frame(height: 1)

            // Cache timestamp indicator (T053)
            cachedDataIndicator

            // Content based on feed type and auth state
            feedContent
        }
    }

    // MARK: - Feed Content (T038, T041-T043)

    @ViewBuilder
    private var feedContent: some View {
        switch appState.selectedFeedType {
        case .trending:
            trendingFeedContent
        case .subscriptions:
            subscriptionFeedContent
        }
    }

    @ViewBuilder
    private var trendingFeedContent: some View {
        if appState.isTrendingLoading && viewModel.videos.isEmpty {
            loadingView
        } else if let error = appState.feedErrorMessage, viewModel.videos.isEmpty {
            errorView(message: error) {
                Task { await loadTrendingVideos() }
            }
        } else {
            videoListView
        }
    }

    @ViewBuilder
    private var subscriptionFeedContent: some View {
        if !authService.authState.isSignedIn {
            // Not signed in - show sign in prompt (T039)
            SignInPromptView {
                Task {
                    try? await authService.signIn()
                }
            }
        } else {
            // Signed in
            if isLoadingSubscriptions && !appState.subscriptionFeed.hasVideos {
                loadingView
            } else if !appState.subscriptionFeed.hasSubscriptions && !isLoadingSubscriptions {
                // Signed in but no subscriptions (T040)
                NoSubscriptionsView()
            } else if let error = appState.subscriptionFeed.errorMessage {
                errorView(message: error) {
                    Task { await loadSubscriptionFeed() }
                }
            } else if appState.subscriptionFeed.hasVideos {
                videoListView
            } else {
                loadingView
            }
        }
    }

    private var videoListView: some View {
        iPodVideoList(
            videos: viewModel.videos,
            selectedVideo: $selectedVideo,
            onPlay: { video in
                launchVideoPlayer(video: video)
            }
        )
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(0.8)
            Text("Loading...")
                .font(.system(size: 12))
                .foregroundStyle(iPodColors.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Shows cached data with a timestamp indicator (T053)
    @ViewBuilder
    private var cachedDataIndicator: some View {
        if appState.selectedFeedType == .subscriptions,
           appState.subscriptionFeed.hasVideos {
            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .font(.system(size: 10))
                Text("Updated \(appState.subscriptionFeed.lastRefreshedFormatted)")
                    .font(.system(size: 10))
            }
            .foregroundStyle(iPodColors.secondaryText)
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
    }

    private func errorView(message: String, onRetry: @escaping () -> Void) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 32))
                .foregroundColor(.orange)

            Text("Something went wrong")
                .font(.headline)

            Text(message)
                .font(.caption)
                .foregroundStyle(iPodColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button("Retry", action: onRetry)
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Floating Video Player

    @ViewBuilder
    private func floatingVideoPlayer(video: Video) -> some View {
        ZStack(alignment: .topLeading) {
            // Clean video player
            VideoPlayerView(video: video)

            // Minimal back button (top-left, fades with controls)
            Button {
                returnToList()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(.black.opacity(0.5))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 15, x: 0, y: 8)
    }
}

// MARK: - iPod Video List

/// Compact video list styled for the iPod interface
/// Interaction: single click/arrows = select, double-click/Enter = play
/// Hover: subtle gray highlight distinct from selection blue
struct iPodVideoList: View {
    let videos: [Video]
    @Binding var selectedVideo: Video?
    let onPlay: (Video) -> Void

    @State private var selectedIndex: Int = 0
    @State private var hoveredIndex: Int? = nil
    @FocusState private var isFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(videos.enumerated()), id: \.element.id) { index, video in
                        iPodCompactRow(
                            video: video,
                            isSelected: index == selectedIndex,
                            isHovered: index == hoveredIndex && index != selectedIndex
                        )
                        .id(video.id)
                        .onHover { hovering in
                            withAnimation(.easeInOut(duration: 0.1)) {
                                hoveredIndex = hovering ? index : nil
                            }
                        }
                        .onTapGesture(count: 2) {
                            // Double-click: play video
                            selectedIndex = index
                            selectedVideo = video
                            onPlay(video)
                        }
                        .onTapGesture(count: 1) {
                            // Single click: just select
                            selectedIndex = index
                            selectedVideo = video
                        }
                    }
                }
            }
            .focusable()
            .focused($isFocused)
            .onKeyPress(.upArrow) {
                moveSelection(by: -1, proxy: proxy)
                return .handled
            }
            .onKeyPress(.downArrow) {
                moveSelection(by: 1, proxy: proxy)
                return .handled
            }
            .onKeyPress(.return) {
                if let video = selectedVideo {
                    onPlay(video)
                }
                return .handled
            }
            .onAppear {
                isFocused = true
            }
        }
    }

    private func moveSelection(by delta: Int, proxy: ScrollViewProxy) {
        let newIndex = selectedIndex + delta
        guard newIndex >= 0 && newIndex < videos.count else { return }
        selectedIndex = newIndex
        selectedVideo = videos[newIndex]

        withAnimation(.easeInOut(duration: 0.1)) {
            proxy.scrollTo(videos[newIndex].id, anchor: .center)
        }
    }
}

// MARK: - iPod Compact Row

/// Classic iPod-style row with full-width blue selection bar and subtle hover highlight.
/// Priority: selection (blue) > hover (gray) > default (clear)
struct iPodCompactRow: View {
    let video: Video
    let isSelected: Bool
    var isHovered: Bool = false

    /// Subtle hover color - 5% gray opacity for distinction from selection
    private let hoverColor = Color(white: 0.5, opacity: 0.08)

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(video.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isSelected ? .white : iPodColors.primaryText)
                    .lineLimit(1)

                Text(video.channelName)
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : iPodColors.secondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            // Duration
            if let duration = video.formattedDuration {
                Text(duration)
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(isSelected ? .white.opacity(0.9) : iPodColors.secondaryText)
            }

            // Chevron
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(isSelected ? .white.opacity(0.7) : iPodColors.secondaryText.opacity(0.5))
                .padding(.leading, 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(rowBackground)
        .contentShape(Rectangle())
        .animation(.easeInOut(duration: 0.1), value: isHovered)
    }

    /// Row background color based on state priority: selection > hover > clear
    private var rowBackground: Color {
        if isSelected {
            return iPodColors.selectionBlue
        } else if isHovered {
            return hoverColor
        } else {
            return Color.clear
        }
    }
}

// MARK: - Preview

#Preview("iPod Interface") {
    iPodContainerView()
        .frame(width: WindowConstants.listSize.width, height: WindowConstants.listSize.height)
        .background(Color.gray.opacity(0.2))
}
