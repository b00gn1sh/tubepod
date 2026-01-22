import SwiftUI

/// iPod-style video list with text-only rows, full-width blue selection bar, and keyboard navigation.
public struct VideoListView: View {
    @ObservedObject var viewModel: VideoListViewModel
    @Binding var selectedVideo: Video?

    /// Callback when a video is activated (Enter key or double-click)
    var onVideoActivated: ((Video) -> Void)?

    @State private var selectedIndex: Int = 0
    @State private var hoveredVideoId: String?
    @FocusState private var isFocused: Bool

    public init(
        viewModel: VideoListViewModel,
        selectedVideo: Binding<Video?>,
        onVideoActivated: ((Video) -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self._selectedVideo = selectedVideo
        self.onVideoActivated = onVideoActivated
    }

    public var body: some View {
        Group {
            if viewModel.isLoading && viewModel.videos.isEmpty {
                loadingView
            } else if let error = viewModel.error, viewModel.videos.isEmpty {
                errorView(error)
            } else if viewModel.videos.isEmpty {
                emptyView
            } else {
                videoList
            }
        }
        .background(iPodColors.background)
        .focusable()
        .focused($isFocused)
        .onKeyPress(.upArrow) {
            moveSelection(by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveSelection(by: 1)
            return .handled
        }
        .onKeyPress(.return) {
            activateSelectedVideo()
            return .handled
        }
        .onKeyPress(keys: [.space]) { _ in
            activateSelectedVideo()
            return .handled
        }
        .onAppear {
            isFocused = true
            updateSelectedVideo()
        }
        .onChange(of: viewModel.videos) { _, newVideos in
            // Clamp selection to valid range when videos change
            if newVideos.isEmpty {
                selectedIndex = 0
                selectedVideo = nil
            } else if selectedIndex >= newVideos.count {
                selectedIndex = max(0, newVideos.count - 1)
                updateSelectedVideo()
            }
        }
    }

    // MARK: - Video List

    private var videoList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(viewModel.videos.enumerated()), id: \.element.id) { index, video in
                        videoRow(for: video, at: index)
                            .id(video.id)
                    }
                }
            }
            .onChange(of: selectedIndex) { _, newIndex in
                // Scroll to keep selection visible
                if newIndex >= 0 && newIndex < viewModel.videos.count {
                    withAnimation(.easeInOut(duration: 0.1)) {
                        proxy.scrollTo(viewModel.videos[newIndex].id, anchor: .center)
                    }
                }
            }
        }
        .background(iPodColors.background)
    }

    private func videoRow(for video: Video, at index: Int) -> some View {
        let isSelected = index == selectedIndex
        let isHovered = hoveredVideoId == video.id && !isSelected

        return iPodListRowView(video: video, isSelected: isSelected, isHovered: isHovered)
            .onHover { hovering in
                hoveredVideoId = hovering ? video.id : nil
            }
            .onTapGesture(count: 2) {
                selectedIndex = index
                updateSelectedVideo()
                activateSelectedVideo()
            }
            .onTapGesture(count: 1) {
                selectedIndex = index
                updateSelectedVideo()
            }
    }

    // MARK: - Keyboard Navigation

    private func moveSelection(by delta: Int) {
        let newIndex = selectedIndex + delta
        guard newIndex >= 0 && newIndex < viewModel.videos.count else { return }

        selectedIndex = newIndex
        updateSelectedVideo()
    }

    private func updateSelectedVideo() {
        guard !viewModel.videos.isEmpty,
              selectedIndex >= 0 && selectedIndex < viewModel.videos.count else {
            selectedVideo = nil
            return
        }
        selectedVideo = viewModel.videos[selectedIndex]
    }

    private func activateSelectedVideo() {
        guard let video = selectedVideo else { return }
        onVideoActivated?(video)
    }

    // MARK: - State Views

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(0.8)
            Text("Loading...")
                .font(.system(size: 13))
                .foregroundStyle(iPodColors.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ error: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 32))
                .foregroundStyle(iPodColors.secondaryText)
            Text(error)
                .font(.system(size: 13))
                .foregroundStyle(iPodColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button("Retry") {
                Task {
                    await viewModel.refresh()
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "play.rectangle.on.rectangle")
                .font(.system(size: 32))
                .foregroundStyle(iPodColors.secondaryText)
            Text("No videos")
                .font(.system(size: 14))
                .foregroundStyle(iPodColors.secondaryText)
            Text("Sign in to browse your subscriptions")
                .font(.system(size: 12))
                .foregroundStyle(iPodColors.secondaryText.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - View Model

/// View model for the video list, manages fetching and state.
@MainActor
public final class VideoListViewModel: ObservableObject {
    @Published public var videos: [Video] = []
    @Published public var isLoading = false
    @Published public var error: String?

    private let apiService = YouTubeAPIService.shared

    public init() {}

    /// Load trending videos (requires API key)
    public func loadTrending() async {
        isLoading = true
        error = nil

        do {
            videos = try await apiService.fetchTrendingVideos()
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    /// Search for videos (requires API key)
    public func search(query: String) async {
        guard !query.isEmpty else {
            videos = []
            return
        }

        isLoading = true
        error = nil

        do {
            videos = try await apiService.searchVideos(query: query)
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    /// Load a specific video by ID (works without API key via oEmbed)
    public func loadVideo(id: String) async {
        isLoading = true
        error = nil

        do {
            let video = try await apiService.fetchVideo(videoId: id)
            videos = [video]
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    /// Load multiple videos by IDs
    public func loadVideos(ids: [String]) async {
        isLoading = true
        error = nil

        var loadedVideos: [Video] = []
        for id in ids {
            do {
                let video = try await apiService.fetchVideo(videoId: id)
                loadedVideos.append(video)
            } catch {
                // Continue with other videos on individual failure
                print("Failed to load video \(id): \(error)")
            }
        }

        videos = loadedVideos
        isLoading = false
    }

    /// Set videos directly (for use with pre-fetched data)
    public func setVideos(_ videos: [Video]) {
        self.videos = videos
        self.error = nil
    }

    /// Refresh current content
    public func refresh() async {
        let currentIds = videos.map { $0.id }
        if !currentIds.isEmpty {
            await loadVideos(ids: currentIds)
        }
    }

    /// Add sample videos for testing (no API key needed)
    public func loadSampleVideos() {
        videos = [
            Video(id: "dQw4w9WgXcQ", title: "Rick Astley - Never Gonna Give You Up", channelName: "Rick Astley", channelId: nil, duration: 213, viewCount: 1_500_000_000, publishedAt: nil, thumbnailURL: nil),
            Video(id: "jNQXAC9IVRw", title: "Me at the zoo", channelName: "jawed", channelId: nil, duration: 19, viewCount: 300_000_000, publishedAt: nil, thumbnailURL: nil),
            Video(id: "9bZkp7q19f0", title: "PSY - GANGNAM STYLE", channelName: "officialpsy", channelId: nil, duration: 253, viewCount: 5_000_000_000, publishedAt: nil, thumbnailURL: nil),
            Video(id: "kJQP7kiw5Fk", title: "Luis Fonsi - Despacito ft. Daddy Yankee", channelName: "Luis Fonsi", channelId: nil, duration: 282, viewCount: 8_000_000_000, publishedAt: nil, thumbnailURL: nil),
            Video(id: "JGwWNGJdvx8", title: "Ed Sheeran - Shape of You", channelName: "Ed Sheeran", channelId: nil, duration: 263, viewCount: 6_000_000_000, publishedAt: nil, thumbnailURL: nil),
        ]
    }
}

// MARK: - Preview

#Preview("Video List") {
    let viewModel = VideoListViewModel()
    viewModel.loadSampleVideos()

    return VideoListView(
        viewModel: viewModel,
        selectedVideo: .constant(nil)
    ) { video in
        print("Activated: \(video.title)")
    }
    .frame(width: 400, height: 600)
}

#Preview("Empty List") {
    let viewModel = VideoListViewModel()

    return VideoListView(
        viewModel: viewModel,
        selectedVideo: .constant(nil)
    )
    .frame(width: 400, height: 600)
}
