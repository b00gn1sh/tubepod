import SwiftUI
import AppKit

/// Compact floating mini-player view.
public struct MiniPlayerView: View {
    @EnvironmentObject private var appState: AppState

    public var body: some View {
        YouTubeWebView()
            .frame(minWidth: WindowConfig.miniPlayerMinSize.width,
                   minHeight: WindowConfig.miniPlayerMinSize.height)
            .background(WindowAccessor { window in
                WindowManager.shared.configureMiniPlayer(window)
            })
    }

    public init() {}
}

/// Helper to access the NSWindow from SwiftUI
private struct WindowAccessor: NSViewRepresentable {
    let callback: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                callback(window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
