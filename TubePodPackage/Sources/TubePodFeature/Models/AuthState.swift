import Foundation

/// Represents the user's authentication state for YouTube/Google OAuth.
public struct AuthState: Equatable, Sendable {
    /// Whether the user is currently signed in
    public var isSignedIn: Bool

    /// OAuth access token (short-lived)
    public var accessToken: String?

    /// OAuth refresh token (long-lived)
    public var refreshToken: String?

    /// Access token expiry time
    public var expiresAt: Date?

    /// User's email address
    public var userEmail: String?

    /// User's display name
    public var userName: String?

    /// User's Google profile picture URL
    public var avatarURL: URL?

    public init(
        isSignedIn: Bool = false,
        accessToken: String? = nil,
        refreshToken: String? = nil,
        expiresAt: Date? = nil,
        userEmail: String? = nil,
        userName: String? = nil,
        avatarURL: URL? = nil
    ) {
        self.isSignedIn = isSignedIn
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
        self.userEmail = userEmail
        self.userName = userName
        self.avatarURL = avatarURL
    }

    /// Whether the access token is expired or about to expire
    public var isTokenExpired: Bool {
        guard let expiresAt = expiresAt else { return true }
        // Consider expired if less than 5 minutes remaining
        return Date().addingTimeInterval(5 * 60) >= expiresAt
    }

    /// Signed out state
    public static let signedOut = AuthState()
}

// MARK: - Auth Errors

/// Errors that can occur during authentication
public enum AuthError: LocalizedError {
    case userCancelled
    case networkError(underlying: Error)
    case invalidResponse
    case notSignedIn
    case refreshFailed
    case tokenExchangeFailed

    public var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "Sign in was cancelled."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from authentication server."
        case .notSignedIn:
            return "Not signed in. Please sign in first."
        case .refreshFailed:
            return "Failed to refresh authentication. Please sign in again."
        case .tokenExchangeFailed:
            return "Failed to complete sign in. Please try again."
        }
    }
}
