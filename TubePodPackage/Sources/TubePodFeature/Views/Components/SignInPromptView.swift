import SwiftUI

/// Prompt shown when user selects Subscriptions feed but is not signed in.
/// Encourages sign-in with a clear call to action.
public struct SignInPromptView: View {
    let onSignIn: () -> Void

    public init(onSignIn: @escaping () -> Void) {
        self.onSignIn = onSignIn
    }

    public var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("Sign in to YouTube")
                .font(.headline)

            Text("View videos from your subscribed channels")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onSignIn) {
                HStack(spacing: 8) {
                    Image(systemName: "play.rectangle.fill")
                        .foregroundColor(.red)
                    Text("Sign in with Google")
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
struct SignInPromptView_Previews: PreviewProvider {
    static var previews: some View {
        SignInPromptView(onSignIn: {})
            .frame(width: 300, height: 300)
    }
}
#endif
