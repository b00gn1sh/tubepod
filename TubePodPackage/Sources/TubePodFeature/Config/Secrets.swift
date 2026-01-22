import Foundation

/// OAuth credentials for Google/YouTube API authentication.
/// Replace the placeholder values with your actual credentials from Google Cloud Console.
///
/// To set up:
/// 1. Go to https://console.cloud.google.com/apis/credentials
/// 2. Create a new OAuth 2.0 Client ID (choose "iOS" app type)
/// 3. Copy the Client ID and Client Secret and paste them below
/// 4. Enable the YouTube Data API v3 in your project
public enum Secrets {
    /// Google OAuth 2.0 Client ID for iOS/macOS app
    /// Format: "xxxxxxxxxxxx-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.apps.googleusercontent.com"
    public static let googleClientID = "YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com"

    /// Google OAuth 2.0 Client Secret for iOS/macOS app
    /// Note: iOS OAuth clients do have a client secret that must be included in token exchange
    /// Find this in your downloaded client_secret JSON or in Google Cloud Console
    public static let googleClientSecret = "YOUR_GOOGLE_CLIENT_SECRET"

    /// OAuth redirect URI (must match Info.plist URL scheme)
    public static let oauthRedirectURI = "com.tubepod.auth:/oauth2callback"

    /// YouTube Data API v3 key (optional, for non-authenticated requests like trending videos)
    public static let youtubeAPIKey: String? = nil
}
