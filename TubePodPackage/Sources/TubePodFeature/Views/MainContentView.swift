import SwiftUI

/// Main content view with iPod-style split layout.
/// Left side: Video list. Right side: Video player.
public struct MainContentView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var listViewModel = VideoListViewModel()
    @State private var selectedVideo: Video?
    @State private var searchText = ""
    @State private var showingURLInput = false
    @State private var urlInput = ""

    public init() {}

    public var body: some View {
        HSplitView {
            // Left: Video list
            videoListPanel
                .frame(minWidth: 280, idealWidth: 350, maxWidth: 450)

            // Right: Video player
            VideoPlayerView(video: selectedVideo)
                .frame(minWidth: 400)
        }
        .frame(minWidth: WindowConfig.mainSize.width,
               minHeight: WindowConfig.mainSize.height)
        .onAppear {
            listViewModel.loadSampleVideos()
        }
    }

    // MARK: - Video List Panel

    private var videoListPanel: some View {
        VStack(spacing: 0) {
            // Header with search
            headerView

            Divider()

            // Video list
            VideoListView(
                viewModel: listViewModel,
                selectedVideo: $selectedVideo
            )
        }
        .background(Color.white)
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 8) {
            // Search field
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 12))

                TextField("Search or paste YouTube URL", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .onSubmit {
                        handleSearchOrURL()
                    }

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)

            // Quick actions
            HStack(spacing: 12) {
                quickActionButton("Trending", icon: "flame") {
                    Task { await listViewModel.loadTrending() }
                }

                quickActionButton("Paste URL", icon: "doc.on.clipboard") {
                    handlePasteURL()
                }

                Spacer()

                // API status indicator
                if YouTubeAPIService.shared.hasAPIKey {
                    Label("API", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.green)
                } else {
                    Label("No API Key", systemImage: "exclamationmark.circle")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }
        }
        .padding(12)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func quickActionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 11))
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    // MARK: - Actions

    private func handleSearchOrURL() {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        // Check if it's a YouTube URL
        if let videoId = extractVideoId(from: text) {
            Task {
                await listViewModel.loadVideo(id: videoId)
                if let video = listViewModel.videos.first {
                    selectedVideo = video
                }
            }
        } else if !text.isEmpty {
            // Treat as search query
            Task {
                await listViewModel.search(query: text)
            }
        }
    }

    private func handlePasteURL() {
        guard let string = NSPasteboard.general.string(forType: .string) else { return }

        if let videoId = extractVideoId(from: string) {
            Task {
                await listViewModel.loadVideo(id: videoId)
                if let video = listViewModel.videos.first {
                    selectedVideo = video
                }
            }
        }
    }

    /// Extract video ID from various YouTube URL formats
    private func extractVideoId(from text: String) -> String? {
        // youtube.com/watch?v=VIDEO_ID
        if let url = URL(string: text),
           let host = url.host,
           host.contains("youtube.com"),
           let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let videoId = components.queryItems?.first(where: { $0.name == "v" })?.value {
            return videoId
        }

        // youtu.be/VIDEO_ID
        if let url = URL(string: text),
           let host = url.host,
           host == "youtu.be" {
            let videoId = url.lastPathComponent
            if !videoId.isEmpty && videoId != "/" {
                return videoId
            }
        }

        // youtube.com/embed/VIDEO_ID
        if let url = URL(string: text),
           url.path.contains("/embed/") {
            let parts = url.path.split(separator: "/")
            if let embedIndex = parts.firstIndex(of: "embed"),
               embedIndex + 1 < parts.count {
                return String(parts[embedIndex + 1])
            }
        }

        // Just a video ID (11 characters, alphanumeric + - and _)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count == 11 && trimmed.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) {
            return trimmed
        }

        return nil
    }
}
