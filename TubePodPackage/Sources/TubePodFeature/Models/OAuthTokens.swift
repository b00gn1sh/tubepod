import Foundation

/// OAuth token response from Google's token endpoint.
/// Decoded from the JSON response when exchanging authorization code for tokens
/// or when refreshing an access token.
public struct OAuthTokens: Codable, Sendable {
    /// The access token for making authenticated API requests
    public let accessToken: String

    /// The refresh token for obtaining new access tokens (only returned on initial auth)
    public let refreshToken: String?

    /// Number of seconds until the access token expires
    public let expiresIn: Int

    /// Token type (always "Bearer" for Google OAuth)
    public let tokenType: String

    /// Space-separated list of granted scopes
    public let scope: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
        case scope
    }

    /// Calculate the expiry date from the current time plus expiresIn seconds
    public var expiresAt: Date {
        Date().addingTimeInterval(TimeInterval(expiresIn))
    }

    public init(
        accessToken: String,
        refreshToken: String? = nil,
        expiresIn: Int,
        tokenType: String = "Bearer",
        scope: String? = nil
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
        self.tokenType = tokenType
        self.scope = scope
    }
}
