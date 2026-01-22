import Foundation
import CoreGraphics

// MARK: - Window Constants

/// Constants for window sizing and animation timing
public struct WindowConstants {
    /// List mode dimensions (iPod classic)
    public static let listSize = CGSize(width: 320, height: 548)

    /// Video mode dimensions (16:9 + control bar)
    public static let videoSize = CGSize(width: 640, height: 400)

    /// Video area only (16:9)
    public static let videoAreaSize = CGSize(width: 640, height: 360)

    /// Control bar height
    public static let controlBarHeight: CGFloat = 40

    /// Morph animation duration in seconds
    public static let morphDuration: TimeInterval = 0.4

    /// Snap zone proximity in pixels
    public static let snapProximity: CGFloat = 20

    /// Controls auto-hide delay in seconds
    public static let controlsAutoHide: TimeInterval = 2.0
}

// MARK: - Window Mode

/// Represents the current display mode of the main window
public enum WindowMode: Equatable, Sendable {
    /// 320x548 iPod list view
    case list
    /// 640x400 video player view (16:9 + controls)
    case video

    /// Size for this window mode
    public var size: CGSize {
        switch self {
        case .list: return WindowConstants.listSize
        case .video: return WindowConstants.videoSize
        }
    }
}

// MARK: - Snap Edge

/// Represents the screen edge or corner where the window is snapped
public enum SnapEdge: Equatable, Sendable, CaseIterable {
    case none           // Free floating
    case top
    case bottom
    case left
    case right
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    /// Whether this is a corner snap (affects both axes)
    public var isCorner: Bool {
        switch self {
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            return true
        default:
            return false
        }
    }

    /// Whether this snap affects the horizontal position
    public var affectsHorizontal: Bool {
        switch self {
        case .left, .right, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return true
        default:
            return false
        }
    }

    /// Whether this snap affects the vertical position
    public var affectsVertical: Bool {
        switch self {
        case .top, .bottom, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return true
        default:
            return false
        }
    }
}

// MARK: - Window Config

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
