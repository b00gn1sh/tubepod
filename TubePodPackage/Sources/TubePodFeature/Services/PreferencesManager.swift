import Foundation

/// Manages UserDefaults persistence for window positions and appearance preference.
public final class PreferencesManager: @unchecked Sendable {
    /// Shared singleton instance
    public static let shared = PreferencesManager()

    // UserDefaults.standard is thread-safe for reads/writes
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let appearanceMode = "appearanceMode"
        static let mainWindowConfig = "mainWindowConfig"
        static let miniPlayerConfig = "miniPlayerConfig"
    }

    private init() {}

    // MARK: - Appearance Mode

    public func loadAppearanceMode() -> AppearanceMode {
        guard let rawValue = defaults.string(forKey: Keys.appearanceMode),
              let mode = AppearanceMode(rawValue: rawValue) else {
            return .light // Default per constitution principle II
        }
        return mode
    }

    public func saveAppearanceMode(_ mode: AppearanceMode) {
        defaults.set(mode.rawValue, forKey: Keys.appearanceMode)
    }

    // MARK: - Main Window Config

    public func loadMainWindowConfig() -> WindowConfig {
        guard let data = defaults.data(forKey: Keys.mainWindowConfig),
              let config = try? JSONDecoder().decode(WindowConfig.self, from: data) else {
            return .defaultMain
        }
        return validateWindowConfig(config, isMainWindow: true)
    }

    public func saveMainWindowConfig(_ config: WindowConfig) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        defaults.set(data, forKey: Keys.mainWindowConfig)
    }

    // MARK: - Mini Player Config

    public func loadMiniPlayerConfig() -> WindowConfig? {
        guard let data = defaults.data(forKey: Keys.miniPlayerConfig),
              let config = try? JSONDecoder().decode(WindowConfig.self, from: data) else {
            return nil
        }
        return validateWindowConfig(config, isMainWindow: false)
    }

    public func saveMiniPlayerConfig(_ config: WindowConfig) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        defaults.set(data, forKey: Keys.miniPlayerConfig)
    }

    // MARK: - Validation

    /// Ensures window config meets size requirements
    private func validateWindowConfig(_ config: WindowConfig, isMainWindow: Bool) -> WindowConfig {
        var validatedConfig = config

        if isMainWindow {
            // Main window has fixed size
            validatedConfig.frame.size = WindowConfig.mainSize
        } else {
            // Mini player has minimum size
            let minSize = WindowConfig.miniPlayerMinSize
            if validatedConfig.frame.width < minSize.width {
                validatedConfig.frame.size.width = minSize.width
            }
            if validatedConfig.frame.height < minSize.height {
                validatedConfig.frame.size.height = minSize.height
            }
        }

        return validatedConfig
    }

    // MARK: - Reset

    /// Resets all preferences to defaults
    public func resetAllPreferences() {
        defaults.removeObject(forKey: Keys.appearanceMode)
        defaults.removeObject(forKey: Keys.mainWindowConfig)
        defaults.removeObject(forKey: Keys.miniPlayerConfig)
    }
}
