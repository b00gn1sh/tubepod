import SwiftUI
import WebKit
import Combine

/// NSViewRepresentable wrapper for WKWebView that loads YouTube.
public struct YouTubeWebView: NSViewRepresentable {
    @EnvironmentObject private var appState: AppState

    public init() {}

    public func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        // Use default data store for cookie persistence
        configuration.websiteDataStore = .default()

        // Configure preferences
        configuration.preferences.isElementFullscreenEnabled = true

        // Add CSS injection user scripts (both start and end for reliability)
        let cssScriptStart = CSSInjector.shared.userScript(for: .light)
        let cssScriptEnd = CSSInjector.shared.userScriptEnd(for: .light)
        configuration.userContentController.addUserScript(cssScriptStart)
        configuration.userContentController.addUserScript(cssScriptEnd)

        // Add JS bridge user script
        let jsBridgeScript = JSBridge.shared.userScript()
        configuration.userContentController.addUserScript(jsBridgeScript)

        // Add message handler for JS → Swift communication
        configuration.userContentController.add(context.coordinator, name: JSBridge.messageHandlerName)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true

        // Enable Web Inspector for debugging (Develop menu > Show Web Inspector)
        #if DEBUG
        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }
        #endif

        // Store webView reference in coordinator for keyboard commands
        context.coordinator.webView = webView

        // Set custom user agent to appear as Safari
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

        // Load YouTube
        if let url = URL(string: "https://www.youtube.com") {
            webView.load(URLRequest(url: url))
        }

        // Set up keyboard shortcut observers
        context.coordinator.setupKeyboardShortcuts()

        return webView
    }

    public func updateNSView(_ webView: WKWebView, context: Context) {
        // Handle navigation from AppState
        if let url = appState.currentURL,
           webView.url != url {
            webView.load(URLRequest(url: url))
        }
    }

    public func makeCoordinator() -> WebViewCoordinator {
        WebViewCoordinator()
    }
}

/// Coordinator handling WKWebView delegates and JS bridge messages.
public class WebViewCoordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    weak var webView: WKWebView?
    private var cancellables = Set<AnyCancellable>()
    private var currentVolume: Double = 1.0

    public override init() {
        super.init()
    }

    // MARK: - Keyboard Shortcuts

    func setupKeyboardShortcuts() {
        // Play/Pause
        NotificationCenter.default.publisher(for: .togglePlayPause)
            .sink { [weak self] _ in
                guard let webView = self?.webView else { return }
                JSBridge.shared.togglePlayPause(in: webView)
            }
            .store(in: &cancellables)

        // Seek Forward (10 seconds)
        NotificationCenter.default.publisher(for: .seekForward)
            .sink { [weak self] _ in
                guard let webView = self?.webView else { return }
                JSBridge.shared.seek(seconds: 10, in: webView)
            }
            .store(in: &cancellables)

        // Seek Backward (10 seconds)
        NotificationCenter.default.publisher(for: .seekBackward)
            .sink { [weak self] _ in
                guard let webView = self?.webView else { return }
                JSBridge.shared.seek(seconds: -10, in: webView)
            }
            .store(in: &cancellables)

        // Volume Up
        NotificationCenter.default.publisher(for: .volumeUp)
            .sink { [weak self] _ in
                guard let self = self, let webView = self.webView else { return }
                self.currentVolume = min(1.0, self.currentVolume + 0.1)
                JSBridge.shared.setVolume(self.currentVolume, in: webView)
            }
            .store(in: &cancellables)

        // Volume Down
        NotificationCenter.default.publisher(for: .volumeDown)
            .sink { [weak self] _ in
                guard let self = self, let webView = self.webView else { return }
                self.currentVolume = max(0.0, self.currentVolume - 0.1)
                JSBridge.shared.setVolume(self.currentVolume, in: webView)
            }
            .store(in: &cancellables)
    }

    // MARK: - WKScriptMessageHandler

    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let typeString = body["type"] as? String else {
            return
        }

        switch typeString {
        case "videoState":
            handleVideoState(body["data"] as? [String: Any])
        case "navigation":
            handleNavigation(body["data"] as? [String: Any])
        case "error":
            handleError(body["data"] as? [String: Any])
        default:
            // Ignore unknown message types (graceful degradation)
            break
        }
    }

    private func handleVideoState(_ data: [String: Any]?) {
        guard let data = data,
              let state = JSVideoState(from: data) else { return }

        Task { @MainActor in
            AppState.shared.updateVideoInfo(
                videoId: state.videoId,
                title: state.title,
                channelName: state.channel,
                currentTime: state.currentTime,
                duration: state.duration,
                isPaused: state.paused
            )
        }
    }

    private func handleNavigation(_ data: [String: Any]?) {
        guard let data = data,
              let navData = JSNavigationData(from: data),
              let url = URL(string: navData.url) else { return }

        Task { @MainActor in
            AppState.shared.currentURL = url
            // Clear video info when navigating away from watch page
            if navData.pageType != "watch" {
                AppState.shared.clearVideoInfo()
            }
        }
    }

    private func handleError(_ data: [String: Any]?) {
        guard let data = data,
              let message = data["message"] as? String else { return }
        // Log errors but don't crash (constitution principle V: Graceful Degradation)
        print("TubePod JS Error: \(message)")
    }

    // MARK: - WKNavigationDelegate

    public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url,
              let host = url.host else {
            return .allow
        }

        // Allow YouTube and Google auth domains
        let allowedDomains = ["youtube.com", "www.youtube.com", "accounts.google.com", "google.com"]
        if allowedDomains.contains(where: { host.hasSuffix($0) }) {
            return .allow
        } else {
            return .cancel
        }
    }

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Re-inject CSS after page load to handle SPA navigation edge cases
        CSSInjector.shared.inject(into: webView, mode: .light)
    }
}
