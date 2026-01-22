import Foundation

/// Type of content displayed in a menu node.
public enum MenuType: Equatable, Hashable, Sendable {
    case home
    case subscriptions
    case library
    case trending
    case search
    case channel(Channel)
    case playlist(Playlist)
    case videoList([Video], title: String)
    case video(Video)
    case signIn
    case history
    case watchLater
    case likedVideos
    case playlists
}

/// Represents a node in the hierarchical navigation structure.
public struct MenuNode: Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let type: MenuType
    public let title: String
    public let subtitle: String?

    /// Whether this node shows a chevron (>) indicating it has children
    public var hasChevron: Bool {
        switch type {
        case .video:
            return false
        case .signIn:
            return false
        default:
            return true
        }
    }

    public init(
        id: UUID = UUID(),
        type: MenuType,
        title: String,
        subtitle: String? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.subtitle = subtitle
    }

    // MARK: - Hashable

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    public static func == (lhs: MenuNode, rhs: MenuNode) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Home Menu Items

extension MenuNode {
    /// Standard home menu items
    public static let homeMenuItems: [MenuNode] = [
        MenuNode(type: .home, title: "Home"),
        MenuNode(type: .subscriptions, title: "Subscriptions"),
        MenuNode(type: .library, title: "Library"),
        MenuNode(type: .trending, title: "Trending"),
        MenuNode(type: .search, title: "Search")
    ]

    /// Library submenu items
    public static let libraryMenuItems: [MenuNode] = [
        MenuNode(type: .history, title: "History"),
        MenuNode(type: .watchLater, title: "Watch Later"),
        MenuNode(type: .likedVideos, title: "Liked Videos"),
        MenuNode(type: .playlists, title: "Playlists")
    ]

    /// Root node for navigation
    public static let root = MenuNode(
        type: .home,
        title: "TubePod"
    )
}
