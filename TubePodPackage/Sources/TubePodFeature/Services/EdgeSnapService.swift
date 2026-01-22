import AppKit
import Combine

// MARK: - Edge Snap Service Protocol

/// Protocol for edge snap detection service
@MainActor
public protocol EdgeSnapServiceProtocol {
    /// Current snap state
    var currentSnapEdge: SnapEdge { get }

    /// All snap zones for the current screen
    var snapZones: [SnapZone] { get }

    /// Publisher for snap edge changes
    var snapEdgePublisher: AnyPublisher<SnapEdge, Never> { get }

    /// Calculate snap zones for the given screen
    func updateSnapZones(for screen: NSScreen)

    /// Detect if window position is within a snap zone
    func detectSnapZone(for windowFrame: CGRect) -> SnapZone?

    /// Snap window to the given edge
    func snapToEdge(_ edge: SnapEdge, window: NSWindow, windowMode: WindowMode)

    /// Detach window from current snap
    func detach()

    /// Calculate snapped frame for a given edge and window mode
    func snappedFrame(for edge: SnapEdge, on screen: NSScreen, windowMode: WindowMode) -> CGRect
}

// MARK: - Edge Snap Service

/// Detects screen edges and handles window snapping
@MainActor
public final class EdgeSnapService: EdgeSnapServiceProtocol, ObservableObject {
    /// Current snap edge
    @Published public private(set) var currentSnapEdge: SnapEdge = .none

    /// All snap zones for the current screen
    @Published public private(set) var snapZones: [SnapZone] = []

    /// Publisher for snap edge changes
    public var snapEdgePublisher: AnyPublisher<SnapEdge, Never> {
        $currentSnapEdge.eraseToAnyPublisher()
    }

    /// Snap proximity in pixels
    private let snapProximity = WindowConstants.snapProximity

    public init() {}

    // MARK: - Public Methods

    /// Calculate snap zones for the given screen
    public func updateSnapZones(for screen: NSScreen) {
        let frame = screen.visibleFrame
        var zones: [SnapZone] = []

        // Corner zones (check these first as they take precedence)
        zones.append(SnapZone(
            edge: .topLeft,
            rect: CGRect(x: frame.minX, y: frame.maxY - snapProximity, width: snapProximity, height: snapProximity)
        ))
        zones.append(SnapZone(
            edge: .topRight,
            rect: CGRect(x: frame.maxX - snapProximity, y: frame.maxY - snapProximity, width: snapProximity, height: snapProximity)
        ))
        zones.append(SnapZone(
            edge: .bottomLeft,
            rect: CGRect(x: frame.minX, y: frame.minY, width: snapProximity, height: snapProximity)
        ))
        zones.append(SnapZone(
            edge: .bottomRight,
            rect: CGRect(x: frame.maxX - snapProximity, y: frame.minY, width: snapProximity, height: snapProximity)
        ))

        // Edge zones (excluding corners)
        zones.append(SnapZone(
            edge: .top,
            rect: CGRect(x: frame.minX + snapProximity, y: frame.maxY - snapProximity, width: frame.width - 2 * snapProximity, height: snapProximity)
        ))
        zones.append(SnapZone(
            edge: .bottom,
            rect: CGRect(x: frame.minX + snapProximity, y: frame.minY, width: frame.width - 2 * snapProximity, height: snapProximity)
        ))
        zones.append(SnapZone(
            edge: .left,
            rect: CGRect(x: frame.minX, y: frame.minY + snapProximity, width: snapProximity, height: frame.height - 2 * snapProximity)
        ))
        zones.append(SnapZone(
            edge: .right,
            rect: CGRect(x: frame.maxX - snapProximity, y: frame.minY + snapProximity, width: snapProximity, height: frame.height - 2 * snapProximity)
        ))

        snapZones = zones
    }

    /// Detect if window position is within a snap zone
    public func detectSnapZone(for windowFrame: CGRect) -> SnapZone? {
        // Check corners first (they take precedence)
        for zone in snapZones where zone.edge.isCorner {
            if isWindowNearZone(windowFrame: windowFrame, zone: zone) {
                return zone
            }
        }

        // Then check edges
        for zone in snapZones where !zone.edge.isCorner {
            if isWindowNearZone(windowFrame: windowFrame, zone: zone) {
                return zone
            }
        }

        return nil
    }

    /// Check if window is near a snap zone
    private func isWindowNearZone(windowFrame: CGRect, zone: SnapZone) -> Bool {
        // Check if any corner of the window is within the snap zone
        let corners = [
            CGPoint(x: windowFrame.minX, y: windowFrame.minY),  // bottom-left
            CGPoint(x: windowFrame.maxX, y: windowFrame.minY),  // bottom-right
            CGPoint(x: windowFrame.minX, y: windowFrame.maxY),  // top-left
            CGPoint(x: windowFrame.maxX, y: windowFrame.maxY)   // top-right
        ]

        for corner in corners {
            if zone.rect.contains(corner) {
                return true
            }
        }

        return false
    }

    /// Snap window to the given edge
    public func snapToEdge(_ edge: SnapEdge, window: NSWindow, windowMode: WindowMode) {
        guard let screen = window.screen ?? NSScreen.main else { return }

        let targetFrame = snappedFrame(for: edge, on: screen, windowMode: windowMode)

        // Animate to snapped position
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.15  // Quick snap
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(targetFrame, display: true)
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                self?.currentSnapEdge = edge
            }
        })
    }

    /// Detach window from current snap
    public func detach() {
        currentSnapEdge = .none
    }

    /// Calculate snapped frame for a given edge and window mode
    public func snappedFrame(for edge: SnapEdge, on screen: NSScreen, windowMode: WindowMode) -> CGRect {
        let visibleFrame = screen.visibleFrame
        let windowSize = windowMode.size

        var frame = CGRect(origin: .zero, size: windowSize)

        switch edge {
        case .none:
            // Centered
            frame.origin.x = visibleFrame.midX - windowSize.width / 2
            frame.origin.y = visibleFrame.midY - windowSize.height / 2

        case .top:
            // Centered horizontally, flush to top
            frame.origin.x = visibleFrame.midX - windowSize.width / 2
            frame.origin.y = visibleFrame.maxY - windowSize.height

        case .bottom:
            // Centered horizontally, flush to bottom
            frame.origin.x = visibleFrame.midX - windowSize.width / 2
            frame.origin.y = visibleFrame.minY

        case .left:
            // Flush to left, centered vertically
            frame.origin.x = visibleFrame.minX
            frame.origin.y = visibleFrame.midY - windowSize.height / 2

        case .right:
            // Flush to right, centered vertically
            frame.origin.x = visibleFrame.maxX - windowSize.width
            frame.origin.y = visibleFrame.midY - windowSize.height / 2

        case .topLeft:
            // Flush to top-left corner
            frame.origin.x = visibleFrame.minX
            frame.origin.y = visibleFrame.maxY - windowSize.height

        case .topRight:
            // Flush to top-right corner
            frame.origin.x = visibleFrame.maxX - windowSize.width
            frame.origin.y = visibleFrame.maxY - windowSize.height

        case .bottomLeft:
            // Flush to bottom-left corner
            frame.origin.x = visibleFrame.minX
            frame.origin.y = visibleFrame.minY

        case .bottomRight:
            // Flush to bottom-right corner
            frame.origin.x = visibleFrame.maxX - windowSize.width
            frame.origin.y = visibleFrame.minY
        }

        return frame
    }
}
