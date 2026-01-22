import SwiftUI

/// Settings view for user preferences.
public struct PreferencesView: View {
    @EnvironmentObject private var appState: AppState

    public var body: some View {
        Form {
            Section("Appearance") {
                Picker("Mode", selection: $appState.appearanceMode) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue.capitalized).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .formStyle(.grouped)
        .frame(width: 300, height: 150)
        .padding()
    }

    public init() {}
}
