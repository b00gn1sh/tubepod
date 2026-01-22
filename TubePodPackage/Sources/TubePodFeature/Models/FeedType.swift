import Foundation

/// Represents the selected video feed type for the main video list.
/// Used by the segmented control to switch between different content sources.
public enum FeedType: String, CaseIterable, Identifiable, Sendable {
    case trending = "Trending"
    case subscriptions = "Subscriptions"

    public var id: String { rawValue }

    /// SF Symbol icon for the feed type
    public var icon: String {
        switch self {
        case .trending:
            return "chart.line.uptrend.xyaxis"
        case .subscriptions:
            return "person.2"
        }
    }

    /// Accessibility label for the feed type
    public var accessibilityLabel: String {
        switch self {
        case .trending:
            return "Trending videos"
        case .subscriptions:
            return "Subscription feed"
        }
    }
}
