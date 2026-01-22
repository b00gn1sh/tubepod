import SwiftUI

// MARK: - Minimal Controls View

/// Braun-inspired minimal video controls positioned below the video area.
/// Features: play/pause, progress bar, volume slider, and time display.
/// Auto-hides after 2 seconds of inactivity.
public struct MinimalControlsView: View {
    @ObservedObject var playbackService: PlaybackService
    @Binding var isVisible: Bool

    /// Track if user is interacting with controls (hovering or dragging)
    @State private var isInteracting = false

    /// Track if user is scrubbing the progress bar
    @State private var isScrubbing = false
    @State private var scrubProgress: Double = 0

    /// Volume state
    @State private var volume: Double = 1.0
    @State private var isVolumeHovered = false

    public init(playbackService: PlaybackService, isVisible: Binding<Bool>) {
        self.playbackService = playbackService
        self._isVisible = isVisible
    }

    public var body: some View {
        HStack(spacing: 16) {
            // Play/Pause button
            playPauseButton

            // Progress bar with seek
            progressBar

            // Time display
            timeDisplay

            // Volume control
            volumeControl
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(controlsBackground)
        .onHover { hovering in
            isInteracting = hovering
        }
    }

    // MARK: - Play/Pause Button

    private var playPauseButton: some View {
        Button(action: {
            playbackService.togglePlayPause()
        }) {
            Image(systemName: playbackService.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(BraunColors.primary)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(playbackService.isPlaying ? "Pause" : "Play")
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Track background
                RoundedRectangle(cornerRadius: 2)
                    .fill(BraunColors.trackBackground)
                    .frame(height: 4)

                // Progress fill
                RoundedRectangle(cornerRadius: 2)
                    .fill(BraunColors.accent)
                    .frame(width: progressWidth(for: geometry.size.width), height: 4)

                // Scrub handle (only visible when hovering)
                Circle()
                    .fill(BraunColors.accent)
                    .frame(width: 12, height: 12)
                    .offset(x: progressWidth(for: geometry.size.width) - 6)
                    .opacity(isScrubbing ? 1 : 0)
            }
            .frame(height: 12)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isScrubbing = true
                        let progress = max(0, min(1, value.location.x / geometry.size.width))
                        scrubProgress = progress
                    }
                    .onEnded { value in
                        let progress = max(0, min(1, value.location.x / geometry.size.width))
                        let seekTime = progress * playbackService.state.duration
                        playbackService.seek(to: seekTime)
                        isScrubbing = false
                    }
            )
            .onTapGesture { location in
                let progress = max(0, min(1, location.x / geometry.size.width))
                let seekTime = progress * playbackService.state.duration
                playbackService.seek(to: seekTime)
            }
        }
        .frame(height: 12)
    }

    private func progressWidth(for totalWidth: CGFloat) -> CGFloat {
        let progress = isScrubbing ? scrubProgress : playbackService.state.progress
        return totalWidth * CGFloat(progress)
    }

    // MARK: - Time Display

    private var timeDisplay: some View {
        Text(playbackService.state.formattedProgress)
            .font(.system(size: 11, weight: .medium).monospacedDigit())
            .foregroundStyle(BraunColors.secondary)
            .frame(minWidth: 70, alignment: .trailing)
    }

    // MARK: - Volume Control

    private var volumeControl: some View {
        HStack(spacing: 6) {
            // Volume icon
            Image(systemName: volumeIconName)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(BraunColors.secondary)
                .frame(width: 16)

            // Volume slider (expanded on hover)
            if isVolumeHovered {
                Slider(value: $volume, in: 0...1)
                    .frame(width: 60)
                    .tint(BraunColors.accent)
                    .onChange(of: volume) { _, newValue in
                        playbackService.setVolume(newValue)
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 4)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isVolumeHovered = hovering
            }
        }
    }

    private var volumeIconName: String {
        if volume == 0 {
            return "speaker.slash.fill"
        } else if volume < 0.33 {
            return "speaker.wave.1.fill"
        } else if volume < 0.66 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }

    // MARK: - Background

    private var controlsBackground: some View {
        BraunColors.controlsBackground
    }
}

// MARK: - Braun Design Colors

/// Braun-inspired color palette for minimal, functional aesthetics.
/// Clean, monochrome with subtle accent color.
public struct BraunColors {
    /// Primary text/icon color - off-black
    public static let primary = Color(white: 0.15)

    /// Secondary text color - medium gray
    public static let secondary = Color(white: 0.45)

    /// Accent color - warm aluminum/silver
    public static let accent = Color(red: 0.3, green: 0.35, blue: 0.4)

    /// Track background - light gray
    public static let trackBackground = Color(white: 0.85)

    /// Controls background - off-white
    public static let controlsBackground = Color(white: 0.96)

    /// Hover state - slightly darker
    public static let hover = Color(white: 0.92)
}

// MARK: - Preview

#Preview("Minimal Controls") {
    VStack {
        MinimalControlsView(
            playbackService: PlaybackService.shared,
            isVisible: .constant(true)
        )
    }
    .frame(width: 640)
    .padding()
    .background(Color.black)
}
