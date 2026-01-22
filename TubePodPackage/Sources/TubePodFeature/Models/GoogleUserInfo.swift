import Foundation

/// User profile information from Google's userinfo endpoint.
/// Fetched after successful OAuth authentication to populate the user's profile.
public struct GoogleUserInfo: Codable, Sendable {
    /// Google user ID (unique identifier)
    public let id: String

    /// User's email address
    public let email: String

    /// User's display name
    public let name: String

    /// URL to the user's profile picture
    public let picture: String?

    /// Whether the email has been verified
    public let verifiedEmail: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case picture
        case verifiedEmail = "verified_email"
    }

    /// Profile picture as URL
    public var pictureURL: URL? {
        picture.flatMap { URL(string: $0) }
    }

    public init(
        id: String,
        email: String,
        name: String,
        picture: String? = nil,
        verifiedEmail: Bool? = nil
    ) {
        self.id = id
        self.email = email
        self.name = name
        self.picture = picture
        self.verifiedEmail = verifiedEmail
    }
}
