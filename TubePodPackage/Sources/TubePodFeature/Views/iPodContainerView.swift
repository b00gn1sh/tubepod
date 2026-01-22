import SwiftUI

/// The main iPod-shaped container - a clean list that IS the window.
/// Double-click or Enter to play a video in a separate floating player.
public struct iPodContainerView: View {
    @StateObject private var viewModel = VideoListViewModel()
    @ObservedObject private var playbackService = PlaybackService.shared

    /// Currently highlighted video in the list
    @State private var selectedVideo: Video?
    /// Whether the floating video player is active
    @State private var isVideoPlaying = false

    public init() {}

    /// Fixed iPod window dimensions
    private let windowWidth: CGFloat = 320
    private let windowHeight: CGFloat = 548

    public var body: some View {
        ZStack {
            if isVideoPlaying, let video = selectedVideo {
                // Video player mode
                floatingVideoPlayer(video: video)
            } else {
                // List mode - this IS the window content
                contentListArea
            }
        }
        .frame(width: windowWidth, height: windowHeight)
        .background(iPodColors.background)
        .onAppear {
            viewModel.loadSampleVideos()
        }
    }

    private func launchVideoPlayer(video: Video) {
        playbackService.play(video: video)
        withAnimation(.easeInOut(duration: 0.3)) {
            isVideoPlaying = true
        }
    }

    // MARK: - Content List Area

    private var contentListArea: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack(alignment: .center) {
                Text("Videos")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(iPodColors.primaryText)

                Spacer()

                Text("\(viewModel.videos.count)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(iPodColors.secondaryText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            // Divider
            Rectangle()
                .fill(iPodColors.divider)
                .frame(height: 1)

            // Scrollable content list
            iPodVideoList(
                videos: viewModel.videos,
                selectedVideo: $selectedVideo,
                onPlay: { video in
                    launchVideoPlayer(video: video)
                }
            )
        }
    }

    // MARK: - Floating Video Player

    @ViewBuilder
    private func floatingVideoPlayer(video: Video) -> some View {
        ZStack(alignment: .topLeading) {
            // Clean video player
            VideoPlayerView(video: video)

            // Minimal back button (top-left, fades with controls)
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isVideoPlaying = false
                }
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
struct iPodVideoList: View {
    let videos: [Video]
    @Binding var selectedVideo: Video?
    let onPlay: (Video) -> Void

    @State private var selectedIndex: Int = 0
    @FocusState private var isFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(videos.enumerated()), id: \.element.id) { index, video in
                        iPodCompactRow(
                            video: video,
                            isSelected: index == selectedIndex
                        )
                        .id(video.id)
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

/// Classic iPod-style row with full-width blue selection bar
struct iPodCompactRow: View {
    let video: Video
    let isSelected: Bool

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
        .background(isSelected ? iPodColors.selectionBlue : Color.clear)
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

#Preview("iPod Interface") {
    iPodContainerView()
        .frame(width: 320, height: 548)
        .background(Color.gray.opacity(0.2))
}
