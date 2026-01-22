import SwiftUI

/// YouTube account button that displays in the title bar.
/// Shows different states: signed out (grayscale), authenticating (spinner), signed in (colored with avatar).
public struct YouTubeAccountButton: View {
    @ObservedObject var authService: AuthService

    /// Whether to show the account menu popover
    @State private var showingMenu = false

    /// Error alert state
    @State private var showingError = false
    @State private var errorMessage = ""

    public init(authService: AuthService = .shared) {
        self.authService = authService
    }

    public var body: some View {
        Button(action: handleTap) {
            buttonContent
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showingMenu, arrowEdge: .bottom) {
            accountMenuContent
        }
        .alert("Sign In Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
            Button("Try Again") {
                Task { await signIn() }
            }
        } message: {
            Text(errorMessage)
        }
        .help(helpText)
        .accessibilityLabel(accessibilityLabel)
    }

    // MARK: - Button Content

    @ViewBuilder
    private var buttonContent: some View {
        ZStack {
            // YouTube icon
            youTubeIcon
                .frame(width: 20, height: 20)

            // Authenticating spinner overlay
            if authService.isAuthenticating {
                ProgressView()
                    .scaleEffect(0.5)
                    .frame(width: 20, height: 20)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Circle())
            }

            // Signed-in avatar badge
            if authService.authState.isSignedIn && !authService.isAuthenticating {
                avatarBadge
                    .offset(x: 8, y: 8)
            }
        }
        .frame(width: 24, height: 24)
    }

    @ViewBuilder
    private var youTubeIcon: some View {
        // Use SF Symbol as YouTube icon placeholder
        // In production, could use actual YouTube logo from Assets
        Image(systemName: "play.rectangle.fill")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .foregroundStyle(iconColor)
    }

    @ViewBuilder
    private var avatarBadge: some View {
        if let avatarURL = authService.authState.avatarURL {
            AsyncImage(url: avatarURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure, .empty:
                    defaultAvatarBadge
                @unknown default:
                    defaultAvatarBadge
                }
            }
            .frame(width: 12, height: 12)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white, lineWidth: 1))
        } else {
            defaultAvatarBadge
        }
    }

    private var defaultAvatarBadge: some View {
        Circle()
            .fill(Color.green)
            .frame(width: 8, height: 8)
            .overlay(Circle().stroke(Color.white, lineWidth: 1))
    }

    // MARK: - Account Menu (for signed-in state)

    @ViewBuilder
    private var accountMenuContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            // User info
            HStack(spacing: 10) {
                if let avatarURL = authService.authState.avatarURL {
                    AsyncImage(url: avatarURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        default:
                            Image(systemName: "person.circle.fill")
                                .resizable()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 40, height: 40)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    if let name = authService.authState.userName {
                        Text(name)
                            .font(.headline)
                    }
                    if let email = authService.authState.userEmail {
                        Text(email)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Divider()

            // Sign Out button
            Button(action: {
                showingMenu = false
                Task { await authService.signOut() }
            }) {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Sign Out")
                }
            }
            .buttonStyle(.plain)
        }
        .padding()
        .frame(minWidth: 200)
    }

    // MARK: - Computed Properties

    private var iconColor: Color {
        if authService.isAuthenticating {
            return .gray.opacity(0.5)
        } else if authService.authState.isSignedIn {
            return Color(red: 1, green: 0, blue: 0) // YouTube red
        } else {
            return .gray
        }
    }

    private var helpText: String {
        if authService.isAuthenticating {
            return "Signing in..."
        } else if authService.authState.isSignedIn {
            return "YouTube account: \(authService.authState.userName ?? "Signed in")"
        } else {
            return "Sign in to YouTube"
        }
    }

    private var accessibilityLabel: String {
        if authService.isAuthenticating {
            return "Signing in to YouTube"
        } else if authService.authState.isSignedIn {
            return "YouTube account menu for \(authService.authState.userName ?? "signed in user")"
        } else {
            return "Sign in to YouTube"
        }
    }

    // MARK: - Actions

    private func handleTap() {
        if authService.isAuthenticating {
            // Cancel not supported in ASWebAuthenticationSession
            return
        }

        if authService.authState.isSignedIn {
            showingMenu.toggle()
        } else {
            Task { await signIn() }
        }
    }

    private func signIn() async {
        do {
            try await authService.signIn()
        } catch AuthError.userCancelled {
            // User cancelled - no error to show
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }
}

// MARK: - Preview

#Preview("Signed Out") {
    YouTubeAccountButton(authService: .shared)
        .padding()
        .background(Color.black.opacity(0.8))
}
