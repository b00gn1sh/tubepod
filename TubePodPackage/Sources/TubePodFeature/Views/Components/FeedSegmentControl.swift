import SwiftUI

/// Segmented control for switching between Trending and Subscriptions feeds.
/// Subscriptions segment is disabled when user is not signed in.
public struct FeedSegmentControl: View {
    @Binding var selectedFeed: FeedType
    let isSignedIn: Bool

    public init(selectedFeed: Binding<FeedType>, isSignedIn: Bool) {
        self._selectedFeed = selectedFeed
        self.isSignedIn = isSignedIn
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(FeedType.allCases) { feed in
                FeedSegmentButton(
                    feed: feed,
                    isSelected: selectedFeed == feed,
                    isEnabled: feed == .trending || isSignedIn,
                    action: {
                        if feed == .trending || isSignedIn {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedFeed = feed
                            }
                        }
                    }
                )
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
        )
    }
}

/// Individual segment button within the control
private struct FeedSegmentButton: View {
    let feed: FeedType
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: feed.icon)
                    .font(.system(size: 11, weight: .medium))
                Text(feed.rawValue)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minWidth: 90)
            .background(
                isSelected
                    ? Color.accentColor.opacity(0.15)
                    : Color.clear
            )
            .foregroundColor(
                isEnabled
                    ? (isSelected ? Color.accentColor : Color.primary)
                    : Color.secondary.opacity(0.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .help(
            isEnabled
                ? "View \(feed.rawValue.lowercased()) videos"
                : "Sign in to view subscriptions"
        )
        .accessibilityLabel(feed.rawValue)
        .accessibilityHint(
            isEnabled
                ? "Double-tap to view \(feed.rawValue.lowercased()) videos"
                : "Sign in to access subscriptions"
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
struct FeedSegmentControl_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            // Signed out - Subscriptions disabled
            FeedSegmentControl(
                selectedFeed: .constant(.trending),
                isSignedIn: false
            )

            // Signed in - Both enabled, Trending selected
            FeedSegmentControl(
                selectedFeed: .constant(.trending),
                isSignedIn: true
            )

            // Signed in - Both enabled, Subscriptions selected
            FeedSegmentControl(
                selectedFeed: .constant(.subscriptions),
                isSignedIn: true
            )
        }
        .padding()
        .frame(width: 300)
    }
}
#endif
