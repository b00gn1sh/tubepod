import Foundation
import SwiftUI
import Combine

/// Protocol for hierarchical menu navigation.
@MainActor
public protocol NavigationServiceProtocol {
    var currentPath: [MenuNode] { get }
    var currentNode: MenuNode { get }
    var canGoBack: Bool { get }

    func push(_ node: MenuNode)
    func pop()
    func popToRoot()
    func navigate(to node: MenuNode)
}

/// Service for managing the iPod-style hierarchical navigation stack.
@MainActor
public final class NavigationService: ObservableObject, NavigationServiceProtocol {
    public static let shared = NavigationService()

    /// Current navigation path (stack of nodes)
    @Published public private(set) var currentPath: [MenuNode] = [.root]

    /// Index of selected item at each level (for state restoration)
    @Published public private(set) var selectedIndices: [UUID: Int] = [:]

    /// Animation direction for transitions
    @Published public private(set) var transitionDirection: TransitionDirection = .none

    /// Duration of slide animations (250ms as per spec)
    public static let animationDuration: Double = 0.25

    private init() {}

    // MARK: - NavigationServiceProtocol

    /// Current node (top of stack)
    public var currentNode: MenuNode {
        currentPath.last ?? .root
    }

    /// Whether we can navigate back
    public var canGoBack: Bool {
        currentPath.count > 1
    }

    /// Push a new node onto the stack with slide-left animation
    public func push(_ node: MenuNode) {
        transitionDirection = .forward
        withAnimation(.easeInOut(duration: Self.animationDuration)) {
            currentPath.append(node)
        }
    }

    /// Pop the top node with slide-right animation
    public func pop() {
        guard canGoBack else { return }
        transitionDirection = .backward
        withAnimation(.easeInOut(duration: Self.animationDuration)) {
            currentPath.removeLast()
        }
    }

    /// Pop to the root node
    public func popToRoot() {
        guard currentPath.count > 1 else { return }
        transitionDirection = .backward
        withAnimation(.easeInOut(duration: Self.animationDuration)) {
            currentPath = [.root]
        }
    }

    /// Navigate directly to a specific node (replaces stack)
    public func navigate(to node: MenuNode) {
        transitionDirection = .forward
        withAnimation(.easeInOut(duration: Self.animationDuration)) {
            currentPath = [.root, node]
        }
    }

    // MARK: - Selection State

    /// Save selected index for a node (for state restoration when going back)
    public func saveSelectedIndex(_ index: Int, for node: MenuNode) {
        selectedIndices[node.id] = index
    }

    /// Get saved selected index for a node
    public func selectedIndex(for node: MenuNode) -> Int {
        selectedIndices[node.id] ?? 0
    }

    /// Clear selection state for a node
    public func clearSelectedIndex(for node: MenuNode) {
        selectedIndices.removeValue(forKey: node.id)
    }

    // MARK: - Breadcrumb

    /// Get breadcrumb titles for current path
    public var breadcrumbTitles: [String] {
        currentPath.map { $0.title }
    }

    /// Get the parent node title (for back button)
    public var parentTitle: String? {
        guard currentPath.count > 1 else { return nil }
        return currentPath[currentPath.count - 2].title
    }
}

// MARK: - Transition Direction

/// Direction of navigation transition for animation
public enum TransitionDirection {
    case none
    case forward  // Slide left (drill down)
    case backward // Slide right (go back)
}

// MARK: - Custom Transition

extension AnyTransition {
    /// iPod-style slide transition based on direction
    public static func iPodSlide(direction: TransitionDirection) -> AnyTransition {
        switch direction {
        case .forward:
            return .asymmetric(
                insertion: .move(edge: .trailing),
                removal: .move(edge: .leading)
            )
        case .backward:
            return .asymmetric(
                insertion: .move(edge: .leading),
                removal: .move(edge: .trailing)
            )
        case .none:
            return .identity
        }
    }
}
