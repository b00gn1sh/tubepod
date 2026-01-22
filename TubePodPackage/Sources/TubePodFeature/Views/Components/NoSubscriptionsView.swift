import SwiftUI

/// Shown when a signed-in user has no YouTube subscriptions.
/// Provides guidance on how to subscribe to channels.
public struct NoSubscriptionsView: View {
    public init() {}

    public var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.stack.badge.plus")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No Subscriptions")
                .font(.headline)

            Text("Subscribe to channels on YouTube to see their videos here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Link(destination: URL(string: "https://www.youtube.com/feed/channels")!) {
                HStack(spacing: 8) {
                    Image(systemName: "safari")
                    Text("Browse Channels")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

#if DEBUG
struct NoSubscriptionsView_Previews: PreviewProvider {
    static var previews: some View {
        NoSubscriptionsView()
            .frame(width: 300, height: 300)
    }
}
#endif
