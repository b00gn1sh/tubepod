import SwiftUI

/// iPod-inspired color constants for TubePod.
public enum iPodColors {
    /// Selection highlight blue (#3478F6) - the iconic iPod selection bar
    public static let selectionBlue = Color(red: 0x34/255, green: 0x78/255, blue: 0xF6/255)

    /// Background white for lists
    public static let background = Color.white

    /// Primary text color
    public static let primaryText = Color.black

    /// Secondary text color (#666666) for subtitles, metadata
    public static let secondaryText = Color(red: 0x66/255, green: 0x66/255, blue: 0x66/255)

    /// Divider/separator color (#CCCCCC)
    public static let divider = Color(red: 0xCC/255, green: 0xCC/255, blue: 0xCC/255)

    /// Hover state background (subtle gray)
    public static let hoverBackground = Color(red: 0xF5/255, green: 0xF5/255, blue: 0xF5/255)

    /// Selected item text (white on blue)
    public static let selectedText = Color.white

    /// Unavailable/error state (grayed out)
    public static let unavailableText = Color(red: 0x99/255, green: 0x99/255, blue: 0x99/255)

    /// Progress bar track color
    public static let progressTrack = Color(red: 0xE0/255, green: 0xE0/255, blue: 0xE0/255)

    /// Progress bar fill color (same as selection blue)
    public static let progressFill = selectionBlue
}

// MARK: - View Modifiers

extension View {
    /// Apply iPod-style selection highlight
    public func iPodSelection(isSelected: Bool) -> some View {
        self
            .background(isSelected ? iPodColors.selectionBlue : Color.clear)
            .foregroundStyle(isSelected ? iPodColors.selectedText : iPodColors.primaryText)
    }

    /// Apply iPod-style hover highlight
    public func iPodHover(isHovered: Bool, isSelected: Bool) -> some View {
        self
            .background(
                isSelected ? iPodColors.selectionBlue :
                isHovered ? iPodColors.hoverBackground : Color.clear
            )
    }
}
