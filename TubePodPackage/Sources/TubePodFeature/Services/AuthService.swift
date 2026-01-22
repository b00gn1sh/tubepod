import Foundation
@preconcurrency import AuthenticationServices
import CryptoKit

/// Protocol for authentication service operations.
@MainActor
public protocol AuthServiceProtocol: ObservableObject {
    /// Current authentication state
    var authState: AuthState { get }

    /// Whether authentication is in progress
    var isAuthenticating: Bool { get }

    /// Initiate sign-in flow
    func signIn() async throws

    /// Sign out and clear all tokens
    func signOut() async

    /// Refresh access token if expired
    func refreshTokenIfNeeded() async throws

    /// Get valid access token (refreshes if needed)
    func getValidAccessToken() async throws -> String

    /// Restore session from Keychain on app launch
    func restoreSession() async
}

// MARK: - Auth Session Helper

/// Helper class to run ASWebAuthenticationSession.
/// Based on the official AppAuth-iOS implementation pattern to avoid Swift concurrency issues.
/// Reference: https://github.com/openid/AppAuth-iOS/blob/master/Sources/AppAuth/macOS/OIDExternalUserAgentMac.m
private final class AuthSessionRunner: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var webAuthenticationSession: ASWebAuthenticationSession?
    private var presentingWindow: NSWindow?
    private var completion: ((Result<URL, Error>) -> Void)?

    override init() {
        super.init()
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return presentingWindow ?? NSWindow()
    }

    /// Start the auth session with a callback (no Swift concurrency)
    func start(
        url: URL,
        callbackScheme: String,
        presentingWindow: NSWindow?,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        print("[AuthSessionRunner] Starting auth session")
        print("[AuthSessionRunner] URL: \(url)")
        print("[AuthSessionRunner] Callback scheme: \(callbackScheme)")

        self.presentingWindow = presentingWindow
        self.completion = completion

        let session = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: callbackScheme
        ) { [weak self] callbackURL, error in
            guard let self = self else { return }

            print("[AuthSessionRunner] Callback received")
            print("[AuthSessionRunner] URL: \(String(describing: callbackURL))")
            print("[AuthSessionRunner] Error: \(String(describing: error))")

            // Clear session reference
            self.webAuthenticationSession = nil

            if let callbackURL = callbackURL {
                print("[AuthSessionRunner] Success!")
                self.completion?(.success(callbackURL))
            } else {
                let authError: AuthError
                if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
                    authError = .userCancelled
                } else if let error = error {
                    authError = .networkError(underlying: error)
                } else {
                    authError = .invalidResponse
                }
                self.completion?(.failure(authError))
            }
            self.completion = nil
        }

        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = true
        self.webAuthenticationSession = session

        let started = session.start()
        print("[AuthSessionRunner] Session started: \(started)")

        if !started {
            self.webAuthenticationSession = nil
            completion(.failure(AuthError.invalidResponse))
            self.completion = nil
        }
    }
}

/// Manages Google OAuth 2.0 authentication for YouTube access.
/// Uses ASWebAuthenticationSession and PKCE for secure native authentication.
@MainActor
public final class AuthService: NSObject, AuthServiceProtocol, ObservableObject {
    // MARK: - Published Properties

    /// Current authentication state
    @Published public private(set) var authState: AuthState = .signedOut

    /// Whether authentication is currently in progress
    @Published public private(set) var isAuthenticating: Bool = false

    /// Last error message for display
    @Published public private(set) var lastError: String?

    // MARK: - Singleton

    /// Shared instance
    public static let shared = AuthService()

    // MARK: - Private Properties

    private var currentAuthSession: ASWebAuthenticationSession?
    private var authSessionRunner: AuthSessionRunner?
    private let session: URLSession
    private let keychainService = KeychainService.shared

    // OAuth configuration
    private var clientID: String {
        // Try environment variable first, then fall back to Secrets
        if let envClientID = ProcessInfo.processInfo.environment["GOOGLE_CLIENT_ID"],
           !envClientID.isEmpty,
           !envClientID.contains("YOUR_") {
            return envClientID
        }
        // Fall back to Secrets.swift (set your client ID there)
        return Secrets.googleClientID
    }

    /// Google OAuth Client Secret - required for iOS OAuth clients during token exchange
    private var clientSecret: String {
        // Try environment variable first, then fall back to Secrets
        if let envClientSecret = ProcessInfo.processInfo.environment["GOOGLE_CLIENT_SECRET"],
           !envClientSecret.isEmpty,
           !envClientSecret.contains("YOUR_") {
            return envClientSecret
        }
        // Fall back to Secrets.swift
        return Secrets.googleClientSecret
    }

    /// Google OAuth redirect URI - uses reversed client ID format required by Google
    /// Format: com.googleusercontent.apps.{CLIENT_ID_PREFIX}:/oauth2redirect
    /// Note: Google iOS clients use "oauth2redirect" (not "oauth2callback")
    private var redirectURI: String {
        // Extract the client ID prefix (everything before .apps.googleusercontent.com)
        let clientIdPrefix = clientID.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
        return "com.googleusercontent.apps.\(clientIdPrefix):/oauth2redirect"
    }

    /// Callback URL scheme for ASWebAuthenticationSession (reversed client ID)
    private var callbackURLScheme: String {
        let clientIdPrefix = clientID.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
        return "com.googleusercontent.apps.\(clientIdPrefix)"
    }
    private let authorizationEndpoint = "https://accounts.google.com/o/oauth2/v2/auth"
    private let tokenEndpoint = "https://oauth2.googleapis.com/token"
    private let userInfoEndpoint = "https://www.googleapis.com/oauth2/v2/userinfo"
    private let scopes = "https://www.googleapis.com/auth/youtube.readonly openid email profile"

    // MARK: - Initialization

    private override init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        self.session = URLSession(configuration: config)
        super.init()
    }

    // MARK: - PKCE Helpers (T009)

    /// Generate a cryptographically random code verifier for PKCE.
    /// Length: 43-128 characters, URL-safe base64 encoding.
    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64URLEncodedString()
    }

    /// Generate code challenge from verifier using SHA256.
    /// Returns Base64URL-encoded SHA256 hash (no padding).
    private func generateCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash).base64URLEncodedString()
    }

    // MARK: - AuthServiceProtocol Implementation

    /// Initiate Google OAuth sign-in flow using ASWebAuthenticationSession.
    public func signIn() async throws {
        guard !isAuthenticating else { return }

        isAuthenticating = true
        lastError = nil

        defer {
            isAuthenticating = false
        }

        do {
            // Generate PKCE values
            let codeVerifier = generateCodeVerifier()
            let codeChallenge = generateCodeChallenge(from: codeVerifier)
            print("[AuthService] Generated PKCE values")

            // Build authorization URL
            guard let authURL = buildAuthorizationURL(codeChallenge: codeChallenge) else {
                print("[AuthService] Failed to build authorization URL")
                throw AuthError.invalidResponse
            }

            // Present authentication session
            print("[AuthService] Presenting auth session...")
            let callbackURL = try await presentAuthSession(url: authURL)
            print("[AuthService] Got callback URL: \(callbackURL)")

            // Extract authorization code from callback
            guard let code = extractAuthorizationCode(from: callbackURL) else {
                print("[AuthService] Failed to extract authorization code")
                throw AuthError.invalidResponse
            }
            print("[AuthService] Extracted authorization code")

            // Exchange code for tokens
            let tokens = try await exchangeCodeForTokens(code: code, codeVerifier: codeVerifier)
            print("[AuthService] Got tokens, access token length: \(tokens.accessToken.count)")

            // Fetch user info
            let userInfo = try await fetchUserInfo(accessToken: tokens.accessToken)
            print("[AuthService] Got user info: \(userInfo.email ?? "no email")")

            // Store tokens in Keychain
            try keychainService.store(
                accessToken: tokens.accessToken,
                refreshToken: tokens.refreshToken ?? "",
                expiresAt: tokens.expiresAt
            )
            print("[AuthService] Stored tokens in keychain")

            // Store user profile in UserDefaults
            saveUserProfile(userInfo)

            // Update state
            authState = AuthState(
                isSignedIn: true,
                accessToken: tokens.accessToken,
                refreshToken: tokens.refreshToken,
                expiresAt: tokens.expiresAt,
                userEmail: userInfo.email,
                userName: userInfo.name,
                avatarURL: userInfo.pictureURL
            )
            print("[AuthService] Sign in complete!")
        } catch {
            print("[AuthService] Sign in failed with error: \(error)")
            throw error
        }
    }

    /// Sign out and clear all stored credentials.
    public func signOut() async {
        // Clear Keychain tokens
        try? keychainService.clearTokens()

        // Clear user profile from UserDefaults
        clearUserProfile()

        // Clear subscription feed cache (T045)
        YouTubeAPIService.shared.clearSubscriptionCache()

        // Reset state
        authState = .signedOut
        lastError = nil
    }

    /// Refresh the access token if it's expired or expiring soon.
    public func refreshTokenIfNeeded() async throws {
        guard authState.isSignedIn else {
            throw AuthError.notSignedIn
        }

        // Check if token is still valid (with 5-minute buffer)
        guard authState.isTokenExpired else {
            return // Token is still valid
        }

        guard let refreshToken = authState.refreshToken, !refreshToken.isEmpty else {
            throw AuthError.refreshFailed
        }

        // Request new access token
        let tokens = try await refreshAccessToken(refreshToken: refreshToken)

        // Update Keychain
        try keychainService.store(
            accessToken: tokens.accessToken,
            refreshToken: refreshToken, // Keep existing refresh token
            expiresAt: tokens.expiresAt
        )

        // Update state
        authState = AuthState(
            isSignedIn: true,
            accessToken: tokens.accessToken,
            refreshToken: refreshToken,
            expiresAt: tokens.expiresAt,
            userEmail: authState.userEmail,
            userName: authState.userName,
            avatarURL: authState.avatarURL
        )
    }

    /// Get a valid access token, refreshing if necessary.
    public func getValidAccessToken() async throws -> String {
        guard authState.isSignedIn else {
            throw AuthError.notSignedIn
        }

        try await refreshTokenIfNeeded()

        guard let token = authState.accessToken else {
            throw AuthError.notSignedIn
        }

        return token
    }

    /// Restore authentication session from Keychain on app launch.
    public func restoreSession() async {
        do {
            let (accessToken, refreshToken, expiresAt) = try keychainService.retrieveTokens()

            // Load user profile from UserDefaults
            let profile = loadUserProfile()

            authState = AuthState(
                isSignedIn: true,
                accessToken: accessToken,
                refreshToken: refreshToken,
                expiresAt: expiresAt,
                userEmail: profile?.email,
                userName: profile?.name,
                avatarURL: profile?.pictureURL
            )

            // Proactively refresh if token is expired
            if authState.isTokenExpired {
                try await refreshTokenIfNeeded()
            }
        } catch {
            // No stored session or invalid - remain signed out
            authState = .signedOut
        }
    }

    // MARK: - Private Helpers

    private func buildAuthorizationURL(codeChallenge: String) -> URL? {
        var components = URLComponents(string: authorizationEndpoint)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent")
        ]
        return components?.url
    }

    private func presentAuthSession(url: URL) async throws -> URL {
        let scheme = self.callbackURLScheme
        print("[AuthService] Redirect URI: \(redirectURI)")
        print("[AuthService] Callback scheme: \(scheme)")

        // Get the presenting window
        let presentingWindow = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first

        // Create and store runner to keep it alive during auth
        let runner = AuthSessionRunner()
        self.authSessionRunner = runner

        // Use withCheckedThrowingContinuation but ensure the callback
        // completes on the main thread where it's safe to resume
        return try await withCheckedThrowingContinuation { continuation in
            // Start on main thread (we're already on MainActor)
            runner.start(
                url: url,
                callbackScheme: scheme,
                presentingWindow: presentingWindow
            ) { [weak self] result in
                // This callback comes from ASWebAuthenticationSession
                // Dispatch to main to ensure we're on the right thread for continuation
                DispatchQueue.main.async {
                    self?.authSessionRunner = nil
                    switch result {
                    case .success(let callbackURL):
                        continuation.resume(returning: callbackURL)
                    case .failure(let error):
                        continuation.resume(throwing: error)
                    }
                }
            }
        }
    }

    private func extractAuthorizationCode(from url: URL) -> String? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        return components?.queryItems?.first(where: { $0.name == "code" })?.value
    }

    private func exchangeCodeForTokens(code: String, codeVerifier: String) async throws -> OAuthTokens {
        print("[AuthService] Exchanging code for tokens...")
        print("[AuthService] Code: \(code.prefix(20))...")
        print("[AuthService] Redirect URI for token exchange: \(redirectURI)")

        var request = URLRequest(url: URL(string: tokenEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "client_id": clientID,
            "client_secret": clientSecret,
            "code": code,
            "code_verifier": codeVerifier,
            "grant_type": "authorization_code",
            "redirect_uri": redirectURI
        ]

        request.httpBody = body
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            print("[AuthService] Token exchange failed: No HTTP response")
            throw AuthError.tokenExchangeFailed
        }

        print("[AuthService] Token exchange response status: \(httpResponse.statusCode)")

        if httpResponse.statusCode != 200 {
            if let errorString = String(data: data, encoding: .utf8) {
                print("[AuthService] Token exchange error: \(errorString)")
            }
            throw AuthError.tokenExchangeFailed
        }

        print("[AuthService] Token exchange successful!")
        return try JSONDecoder().decode(OAuthTokens.self, from: data)
    }

    private func refreshAccessToken(refreshToken: String) async throws -> OAuthTokens {
        var request = URLRequest(url: URL(string: tokenEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "client_id": clientID,
            "client_secret": clientSecret,
            "grant_type": "refresh_token",
            "refresh_token": refreshToken
        ]

        request.httpBody = body
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw AuthError.refreshFailed
        }

        return try JSONDecoder().decode(OAuthTokens.self, from: data)
    }

    private func fetchUserInfo(accessToken: String) async throws -> GoogleUserInfo {
        var request = URLRequest(url: URL(string: userInfoEndpoint)!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw AuthError.invalidResponse
        }

        return try JSONDecoder().decode(GoogleUserInfo.self, from: data)
    }

    // MARK: - User Profile Persistence

    private let userProfileKey = "TubePod_UserProfile"

    private func saveUserProfile(_ userInfo: GoogleUserInfo) {
        if let data = try? JSONEncoder().encode(userInfo) {
            UserDefaults.standard.set(data, forKey: userProfileKey)
        }
    }

    private func loadUserProfile() -> GoogleUserInfo? {
        guard let data = UserDefaults.standard.data(forKey: userProfileKey) else {
            return nil
        }
        return try? JSONDecoder().decode(GoogleUserInfo.self, from: data)
    }

    private func clearUserProfile() {
        UserDefaults.standard.removeObject(forKey: userProfileKey)
    }
}


// MARK: - Data Extension for Base64URL

extension Data {
    /// Encode data as Base64URL (URL-safe base64 without padding).
    func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
