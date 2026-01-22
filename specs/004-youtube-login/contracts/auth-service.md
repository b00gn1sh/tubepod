# Contract: AuthService

**Branch**: `004-youtube-login` | **Date**: 2026-01-22

## Overview

`AuthService` manages Google OAuth 2.0 authentication for YouTube access using ASWebAuthenticationSession and PKCE.

---

## Protocol Definition

```swift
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
}
```

---

## Implementation Responsibilities

### signIn()

1. Generate PKCE code verifier (43-128 URL-safe chars)
2. Compute SHA256 code challenge
3. Build Google authorization URL with:
   - `client_id`: iOS OAuth client ID
   - `redirect_uri`: `com.tubepod.auth:/oauth2callback`
   - `response_type`: `code`
   - `scope`: `https://www.googleapis.com/auth/youtube.readonly openid email profile`
   - `code_challenge`: Base64URL(SHA256(verifier))
   - `code_challenge_method`: `S256`
   - `access_type`: `offline`
   - `prompt`: `consent`
4. Present ASWebAuthenticationSession
5. Handle callback URL, extract authorization code
6. Exchange code + verifier for tokens via POST to `https://oauth2.googleapis.com/token`
7. Fetch user info from `https://www.googleapis.com/oauth2/v2/userinfo`
8. Store tokens in KeychainService
9. Update authState

**Throws**: `AuthError.userCancelled`, `AuthError.tokenExchangeFailed`, `AuthError.networkError`

### signOut()

1. Clear tokens from KeychainService
2. Clear user profile from UserDefaults
3. Reset authState to `.signedOut`
4. Clear subscription cache

**Note**: Does not revoke tokens server-side (user can revoke at accounts.google.com)

### refreshTokenIfNeeded()

1. Check if access token is expired or expiring soon (< 5 min)
2. If valid, return immediately
3. If expired, POST to `https://oauth2.googleapis.com/token` with:
   - `client_id`
   - `grant_type`: `refresh_token`
   - `refresh_token`: stored refresh token
4. Update stored tokens in KeychainService
5. Update authState.expiresAt

**Throws**: `AuthError.refreshFailed`, `AuthError.notSignedIn`

### getValidAccessToken()

1. Check if signed in
2. Call `refreshTokenIfNeeded()`
3. Return access token from authState

**Throws**: `AuthError.notSignedIn`, `AuthError.refreshFailed`

---

## State Transitions

```
┌──────────────┐
│  signedOut   │
└──────────────┘
       │
       │ signIn() called
       ▼
┌──────────────┐
│ authenticating│
└──────────────┘
       │
       ├─── success ───┐
       │               ▼
       │        ┌──────────────┐
       │        │   signedIn   │
       │        └──────────────┘
       │               │
       │               │ signOut() called
       │               │
       │               ▼
       │        ┌──────────────┐
       └─ fail ─│  signedOut   │
                └──────────────┘
```

---

## Error Handling

| Scenario | Error | Recovery |
|----------|-------|----------|
| User cancels auth | `AuthError.userCancelled` | Show nothing, remain signed out |
| Network failure | `AuthError.networkError` | Show retry option |
| Invalid response | `AuthError.invalidResponse` | Log and show generic error |
| Code exchange fails | `AuthError.tokenExchangeFailed` | Ask user to try again |
| Refresh token invalid | `AuthError.refreshFailed` | Force re-authentication |

---

## Dependencies

- `KeychainService`: Token storage
- `AuthenticationServices`: ASWebAuthenticationSession
- `Foundation`: URLSession for token exchange
- `CryptoKit`: SHA256 for PKCE code challenge

---

## Thread Safety

- All public methods are `@MainActor`
- Token exchange uses async/await
- State updates via `@Published` properties
