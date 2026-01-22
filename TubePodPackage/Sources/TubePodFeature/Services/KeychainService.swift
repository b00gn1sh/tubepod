import Foundation
import Security

/// Protocol for secure token storage operations.
public protocol KeychainServiceProtocol {
    func store(accessToken: String, refreshToken: String, expiresAt: Date) throws
    func retrieveTokens() throws -> (accessToken: String, refreshToken: String, expiresAt: Date)
    func clearTokens() throws
}

/// Service for securely storing OAuth tokens in the macOS Keychain.
public final class KeychainService: KeychainServiceProtocol, @unchecked Sendable {
    public static let shared = KeychainService()

    private let service = "com.tubepod.app"
    private let account = "youtube-oauth"

    private init() {}

    // MARK: - KeychainServiceProtocol

    /// Store OAuth tokens securely in Keychain
    public func store(accessToken: String, refreshToken: String, expiresAt: Date) throws {
        let tokenData = TokenData(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiresAt
        )

        let data = try JSONEncoder().encode(tokenData)

        // Delete existing item first
        try? clearTokens()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw KeychainError.storeFailed(status)
        }
    }

    /// Retrieve OAuth tokens from Keychain
    public func retrieveTokens() throws -> (accessToken: String, refreshToken: String, expiresAt: Date) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data else {
            throw KeychainError.notFound
        }

        let tokenData = try JSONDecoder().decode(TokenData.self, from: data)

        return (tokenData.accessToken, tokenData.refreshToken, tokenData.expiresAt)
    }

    /// Clear all stored tokens from Keychain
    public func clearTokens() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)

        // errSecItemNotFound is acceptable (nothing to delete)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }
}

// MARK: - Token Data Structure

private struct TokenData: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
}

// MARK: - Keychain Errors

public enum KeychainError: LocalizedError {
    case storeFailed(OSStatus)
    case notFound
    case deleteFailed(OSStatus)

    public var errorDescription: String? {
        switch self {
        case .storeFailed(let status):
            return "Failed to store tokens in Keychain (status: \(status))"
        case .notFound:
            return "No tokens found in Keychain"
        case .deleteFailed(let status):
            return "Failed to delete tokens from Keychain (status: \(status))"
        }
    }
}
