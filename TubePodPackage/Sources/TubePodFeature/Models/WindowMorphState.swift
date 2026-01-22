import Foundation
import CoreGraphics

// MARK: - Window Morph State

/// Tracks the current state of a morphing transition
public struct WindowMorphState: Equatable, Sendable {
    /// Whether a morph animation is currently in progress
    public var isAnimating: Bool

    /// Source window frame (before morph)
    public var sourceFrame: CGRect

    /// Target window frame (after morph)
    public var targetFrame: CGRect

    /// Current mode being transitioned to
    public var targetMode: WindowMode

    /// Animation progress (0.0 to 1.0)
    public var progress: CGFloat

    public init(
        isAnimating: Bool = false,
        sourceFrame: CGRect = .zero,
        targetFrame: CGRect = .zero,
        targetMode: WindowMode = .list,
        progress: CGFloat = 0
    ) {
        self.isAnimating = isAnimating
        self.sourceFrame = sourceFrame
        self.targetFrame = targetFrame
        self.targetMode = targetMode
        self.progress = progress
    }

    /// Idle state when no animation is in progress
    public static let idle = WindowMorphState(
        isAnimating: false,
        sourceFrame: .zero,
        targetFrame: .zero,
        targetMode: .list,
        progress: 0
    )
}

// MARK: - Snap Zone

/// Represents a region near a screen edge that triggers snapping
public struct SnapZone: Equatable, Sendable {
    /// Which edge this zone represents
    public let edge: SnapEdge

    /// The rectangular region that triggers snapping
    public let rect: CGRect

    /// Whether the window is currently within this zone
    public var isActive: Bool

    public init(edge: SnapEdge, rect: CGRect, isActive: Bool = false) {
        self.edge = edge
        self.rect = rect
        self.isActive = isActive
    }
}

// MARK: - Controls State

/// Tracks the visibility and interaction state of custom video controls
public struct ControlsState: Equatable, Sendable {
    /// Whether controls are currently visible
    public var isVisible: Bool

    /// Timestamp when controls were last shown (for auto-hide)
    public var lastShownAt: Date?

    /// Whether mouse is hovering over controls area
    public var isHovering: Bool

    public init(
        isVisible: Bool = true,
        lastShownAt: Date? = nil,
        isHovering: Bool = false
    ) {
        self.isVisible = isVisible
        self.lastShownAt = lastShownAt
        self.isHovering = isHovering
    }

    /// Initial state with controls visible
    public static let initial = ControlsState(
        isVisible: true,
        lastShownAt: Date(),
        isHovering: false
    )

    /// Hidden state
    public static let hidden = ControlsState(
        isVisible: false,
        lastShownAt: nil,
        isHovering: false
    )
}

// MARK: - List Hover State

/// Tracks which list row is being hovered
public struct ListHoverState: Equatable, Sendable {
    /// Index of the currently hovered row, or nil if none
    public var hoveredIndex: Int?

    /// Whether hover effects should be shown (disabled during scrolling)
    public var isEnabled: Bool

    public init(hoveredIndex: Int? = nil, isEnabled: Bool = true) {
        self.hoveredIndex = hoveredIndex
        self.isEnabled = isEnabled
    }

    /// Default state with no hover
    public static let none = ListHoverState(hoveredIndex: nil, isEnabled: true)
}
