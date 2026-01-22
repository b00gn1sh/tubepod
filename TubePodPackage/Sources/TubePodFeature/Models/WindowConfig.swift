import Foundation
import CoreGraphics

/// Persisted window position and size for restoration between sessions.
public struct WindowConfig: Codable, Equatable, Sendable {
    /// Window position and size
    public var frame: CGRect

    /// Whether window is always-on-top (mini-player only)
    public var isFloating: Bool

    /// Whether window is currently shown
    public var isVisible: Bool

    public init(
        frame: CGRect = CGRect(x: 100, y: 100, width: 320, height: 548),
        isFloating: Bool = false,
        isVisible: Bool = true
    ) {
        self.frame = frame
        self.isFloating = isFloating
        self.isVisible = isVisible
    }

    /// Fixed size for main iPod window (not resizable)
    public static let mainSize = CGSize(width: 320, height: 548)

    /// Minimum size for mini-player (YouTube ToS compliance)
    public static let miniPlayerMinSize = CGSize(width: 200, height: 150)

    /// Default main window configuration - iPod dimensions
    public static let defaultMain = WindowConfig(
        frame: CGRect(x: 100, y: 100, width: 320, height: 548),
        isFloating: false,
        isVisible: true
    )

    /// Default mini-player configuration
    public static let defaultMiniPlayer = WindowConfig(
        frame: CGRect(x: 100, y: 100, width: 320, height: 180),
        isFloating: true,
        isVisible: false
    )
}
