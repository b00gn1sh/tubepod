import SwiftUI

/// iPod-style list row with text-only layout (title, subtitle, duration, chevron).
/// Displays the signature full-width blue selection bar when selected.
public struct iPodListRowView: View {
    let title: String
    let subtitle: String?
    let duration: String?
    let hasChevron: Bool
    let isSelected: Bool
    let isHovered: Bool
    let isUnavailable: Bool

    public init(
        title: String,
        subtitle: String? = nil,
        duration: String? = nil,
        hasChevron: Bool = false,
        isSelected: Bool = false,
        isHovered: Bool = false,
        isUnavailable: Bool = false
    ) {
        self.title = title
        self.subtitle = subtitle
        self.duration = duration
        self.hasChevron = hasChevron
        self.isSelected = isSelected
        self.isHovered = isHovered
        self.isUnavailable = isUnavailable
    }

    public var body: some View {
        HStack(spacing: 8) {
            // Main content
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(titleColor)
                    .lineLimit(1)

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(subtitleColor)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Duration (if present)
            if let duration = duration {
                Text(duration)
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(subtitleColor)
            }

            // Chevron indicator for navigation items
            if hasChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(chevronColor)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor)
        .contentShape(Rectangle())
    }

    // MARK: - Computed Colors

    private var titleColor: Color {
        if isSelected {
            return iPodColors.selectedText
        } else if isUnavailable {
            return iPodColors.unavailableText
        } else {
            return iPodColors.primaryText
        }
    }

    private var subtitleColor: Color {
        if isSelected {
            return iPodColors.selectedText.opacity(0.8)
        } else if isUnavailable {
            return iPodColors.unavailableText
        } else {
            return iPodColors.secondaryText
        }
    }

    private var chevronColor: Color {
        if isSelected {
            return iPodColors.selectedText.opacity(0.8)
        } else {
            return iPodColors.secondaryText
        }
    }

    private var backgroundColor: Color {
        if isSelected {
            return iPodColors.selectionBlue
        } else if isHovered {
            return iPodColors.hoverBackground
        } else {
            return Color.clear
        }
    }
}

// MARK: - Video Row Convenience

extension iPodListRowView {
    /// Create a row for a Video item
    public init(video: Video, isSelected: Bool = false, isHovered: Bool = false) {
        self.title = video.title
        self.subtitle = video.channelName
        self.duration = video.formattedDuration
        self.hasChevron = false
        self.isSelected = isSelected
        self.isHovered = isHovered
        self.isUnavailable = video.isUnavailable
    }
}

// MARK: - Menu Row Convenience

extension iPodListRowView {
    /// Create a row for a MenuNode item
    public init(menuNode: MenuNode, isSelected: Bool = false, isHovered: Bool = false) {
        self.title = menuNode.title
        self.subtitle = menuNode.subtitle
        self.duration = nil
        self.hasChevron = menuNode.hasChevron
        self.isSelected = isSelected
        self.isHovered = isHovered
        self.isUnavailable = false
    }
}

// MARK: - Channel Row Convenience

extension iPodListRowView {
    /// Create a row for a Channel item
    public init(channel: Channel, isSelected: Bool = false, isHovered: Bool = false) {
        self.title = channel.name
        self.subtitle = channel.formattedSubscriberCount
        self.duration = nil
        self.hasChevron = true
        self.isSelected = isSelected
        self.isHovered = isHovered
        self.isUnavailable = false
    }
}

// MARK: - Playlist Row Convenience

extension iPodListRowView {
    /// Create a row for a Playlist item
    public init(playlist: Playlist, isSelected: Bool = false, isHovered: Bool = false) {
        self.title = playlist.title
        self.subtitle = playlist.formattedItemCount
        self.duration = nil
        self.hasChevron = true
        self.isSelected = isSelected
        self.isHovered = isHovered
        self.isUnavailable = false
    }
}

// MARK: - Preview

#Preview("iPod List Rows") {
    VStack(spacing: 0) {
        iPodListRowView(
            title: "Never Gonna Give You Up",
            subtitle: "Rick Astley",
            duration: "3:33",
            isSelected: false
        )

        iPodListRowView(
            title: "Selected Video Title",
            subtitle: "Channel Name",
            duration: "12:34",
            isSelected: true
        )

        iPodListRowView(
            title: "Hovered Video",
            subtitle: "Some Channel",
            duration: "5:00",
            isHovered: true
        )

        iPodListRowView(
            title: "Unavailable Video",
            subtitle: "Deleted Channel",
            duration: "0:00",
            isUnavailable: true
        )

        Divider()

        iPodListRowView(
            title: "Subscriptions",
            hasChevron: true
        )

        iPodListRowView(
            title: "Library",
            hasChevron: true,
            isSelected: true
        )
    }
    .frame(width: 400)
    .background(Color.white)
}
