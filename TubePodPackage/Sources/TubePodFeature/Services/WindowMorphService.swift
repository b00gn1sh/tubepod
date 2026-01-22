import AppKit
import Combine

// MARK: - Window Morph Service Protocol

/// Protocol for window morphing service
@MainActor
public protocol WindowMorphServiceProtocol {
    /// Current morph state
    var state: WindowMorphState { get }

    /// Publisher for state changes
    var statePublisher: AnyPublisher<WindowMorphState, Never> { get }

    /// Morph from current mode to video player mode
    func morphToVideo(window: NSWindow, snapEdge: SnapEdge, completion: (() -> Void)?)

    /// Morph from video mode back to list mode
    func morphToList(window: NSWindow, snapEdge: SnapEdge, completion: (() -> Void)?)

    /// Cancel any in-progress morph animation
    func cancelMorph()
}

// MARK: - Window Morph Service

/// Coordinates window morphing transitions between list and video modes
@MainActor
public final class WindowMorphService: WindowMorphServiceProtocol, ObservableObject {
    /// Current morph state
    @Published public private(set) var state: WindowMorphState = .idle

    /// Publisher for state changes
    public var statePublisher: AnyPublisher<WindowMorphState, Never> {
        $state.eraseToAnyPublisher()
    }

    /// Debounce flag to prevent rapid triggers
    private var lastMorphTime: Date = .distantPast

    public init() {}

    // MARK: - Public Methods

    /// Morph from list mode to video player mode
    public func morphToVideo(window: NSWindow, snapEdge: SnapEdge, completion: (() -> Void)?) {
        // Debounce rapid triggers
        guard Date().timeIntervalSince(lastMorphTime) > 0.5 else { return }
        guard !state.isAnimating else { return }

        lastMorphTime = Date()

        // Calculate target frame
        let targetFrame = calculateTargetFrame(
            from: window.frame,
            to: .video,
            snapEdge: snapEdge
        )

        // Update state
        state = WindowMorphState(
            isAnimating: true,
            sourceFrame: window.frame,
            targetFrame: targetFrame,
            targetMode: .video,
            progress: 0
        )

        // Perform animation
        animateWindowFrame(window: window, to: targetFrame, mode: .video) { [weak self] in
            self?.state = .idle
            if let snappableWindow = window as? SnappableWindow {
                snappableWindow.updateSizeConstraints(for: .video)
            }
            completion?()
        }
    }

    /// Morph from video mode back to list mode
    public func morphToList(window: NSWindow, snapEdge: SnapEdge, completion: (() -> Void)?) {
        // Debounce rapid triggers
        guard Date().timeIntervalSince(lastMorphTime) > 0.5 else { return }
        guard !state.isAnimating else { return }

        lastMorphTime = Date()

        // Always calculate from current position - user may have moved the window
        let targetFrame = calculateTargetFrame(
            from: window.frame,
            to: .list,
            snapEdge: snapEdge
        )

        // Update state
        state = WindowMorphState(
            isAnimating: true,
            sourceFrame: window.frame,
            targetFrame: targetFrame,
            targetMode: .list,
            progress: 0
        )

        // Perform animation
        animateWindowFrame(window: window, to: targetFrame, mode: .list) { [weak self] in
            self?.state = .idle
            if let snappableWindow = window as? SnappableWindow {
                snappableWindow.updateSizeConstraints(for: .list)
            }
            completion?()
        }
    }

    /// Cancel any in-progress morph animation
    public func cancelMorph() {
        // NSAnimationContext doesn't have a built-in cancel, but we can update state
        state = .idle
    }

    // MARK: - Private Methods

    /// Calculate the target frame for morphing
    private func calculateTargetFrame(from sourceFrame: CGRect, to targetMode: WindowMode, snapEdge: SnapEdge) -> CGRect {
        let targetSize = targetMode.size
        var targetFrame = sourceFrame

        targetFrame.size = targetSize

        // Adjust position based on snap edge
        switch snapEdge {
        case .none:
            // Expand/contract from center
            let deltaWidth = targetSize.width - sourceFrame.width
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.x -= deltaWidth / 2
            targetFrame.origin.y -= deltaHeight / 2

        case .left:
            // Keep left edge fixed, expand right
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.y -= deltaHeight / 2

        case .right:
            // Keep right edge fixed, expand left
            let deltaWidth = targetSize.width - sourceFrame.width
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.x -= deltaWidth
            targetFrame.origin.y -= deltaHeight / 2

        case .top:
            // Keep top edge fixed, expand down
            let deltaWidth = targetSize.width - sourceFrame.width
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.x -= deltaWidth / 2
            targetFrame.origin.y -= deltaHeight

        case .bottom:
            // Keep bottom edge fixed, expand up
            let deltaWidth = targetSize.width - sourceFrame.width
            targetFrame.origin.x -= deltaWidth / 2

        case .topLeft:
            // Keep top-left corner fixed
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.y -= deltaHeight

        case .topRight:
            // Keep top-right corner fixed
            let deltaWidth = targetSize.width - sourceFrame.width
            let deltaHeight = targetSize.height - sourceFrame.height
            targetFrame.origin.x -= deltaWidth
            targetFrame.origin.y -= deltaHeight

        case .bottomLeft:
            // Keep bottom-left corner fixed (default behavior)
            break

        case .bottomRight:
            // Keep bottom-right corner fixed
            let deltaWidth = targetSize.width - sourceFrame.width
            targetFrame.origin.x -= deltaWidth
        }

        // Ensure window stays on screen
        if let screen = NSScreen.main {
            let visibleFrame = screen.visibleFrame
            targetFrame = constrainToScreen(frame: targetFrame, screen: visibleFrame)
        }

        return targetFrame
    }

    /// Constrain a frame to stay within the visible screen area
    private func constrainToScreen(frame: CGRect, screen: CGRect) -> CGRect {
        var constrained = frame

        // Keep within horizontal bounds
        if constrained.origin.x < screen.origin.x {
            constrained.origin.x = screen.origin.x
        }
        if constrained.maxX > screen.maxX {
            constrained.origin.x = screen.maxX - constrained.width
        }

        // Keep within vertical bounds
        if constrained.origin.y < screen.origin.y {
            constrained.origin.y = screen.origin.y
        }
        if constrained.maxY > screen.maxY {
            constrained.origin.y = screen.maxY - constrained.height
        }

        return constrained
    }

    /// Animate window frame change with easeInOut timing
    private func animateWindowFrame(window: NSWindow, to targetFrame: CGRect, mode: WindowMode, completion: @escaping @MainActor () -> Void) {
        // First, remove size constraints to allow animation
        window.minSize = .zero
        window.maxSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = WindowConstants.morphDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            context.allowsImplicitAnimation = true

            window.animator().setFrame(targetFrame, display: true)
        }, completionHandler: { [weak window] in
            Task { @MainActor in
                guard let window = window else { return }
                // Restore size constraints after animation
                let size = mode.size
                window.minSize = size
                window.maxSize = size

                // Update hosting view frame
                if let hostingView = window.contentView {
                    hostingView.frame = NSRect(origin: .zero, size: size)
                }

                completion()
            }
        })
    }
}
