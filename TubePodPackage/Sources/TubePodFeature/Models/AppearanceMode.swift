import Foundation

/// User preference for light or dark appearance.
public enum AppearanceMode: String, Codable, CaseIterable {
    /// iPod-style white background (default per constitution)
    case light

    /// Dark theme for low-light use
    case dark

    /// CSS file name for this appearance mode
    public var cssFileName: String {
        switch self {
        case .light:
            return "light-mode"
        case .dark:
            return "dark-mode"
        }
    }
}
