import Foundation
import WebKit

/// Handles CSS injection into WKWebView for TubePod styling.
/// Updated January 2026 with current YouTube DOM selectors.
@MainActor
public final class CSSInjector {
    /// Shared singleton instance
    public static let shared = CSSInjector()

    private init() {}

    /// Returns the CSS content for the given appearance mode.
    public func css(for mode: AppearanceMode) -> String {
        switch mode {
        case .light:
            return lightModeCSS
        case .dark:
            return darkModeCSS
        }
    }

    /// Creates WKUserScripts for CSS injection at both document start and end.
    public func userScript(for mode: AppearanceMode) -> WKUserScript {
        let css = css(for: mode)
        let js = createInjectionScript(css: css)
        // Inject at document start to catch early rendering
        return WKUserScript(
            source: js,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false  // Also inject in iframes
        )
    }

    /// Creates an additional user script for document end injection.
    public func userScriptEnd(for mode: AppearanceMode) -> WKUserScript {
        let css = css(for: mode)
        let js = createInjectionScript(css: css)
        return WKUserScript(
            source: js,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
    }

    /// Injects CSS into an existing WKWebView.
    public func inject(into webView: WKWebView, mode: AppearanceMode) {
        let css = css(for: mode)
        let js = createInjectionScript(css: css)
        webView.evaluateJavaScript(js) { _, error in
            if let error = error {
                print("TubePod CSS injection error: \(error.localizedDescription)")
            }
        }
    }

    /// Creates the JavaScript for injecting CSS and observing SPA navigation.
    private func createInjectionScript(css: String) -> String {
        // Escape for JSON string embedding
        let escapedCSS = css
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "")

        return """
        (function() {
            console.log('[TubePod] CSS injection starting...');

            var cssContent = "\(escapedCSS)";

            function injectStyles() {
                try {
                    var existing = document.getElementById('tubepod-styles');
                    if (existing) existing.remove();

                    var style = document.createElement('style');
                    style.id = 'tubepod-styles';
                    style.type = 'text/css';
                    style.appendChild(document.createTextNode(cssContent));

                    // Try to append to head, or documentElement if head not ready
                    var target = document.head || document.documentElement;
                    target.appendChild(style);
                    console.log('[TubePod] CSS injected into:', target.tagName, 'length:', cssContent.length);
                } catch (e) {
                    console.error('[TubePod] CSS injection error:', e);
                }
            }

            // Inject immediately
            injectStyles();

            // Also inject when DOM is ready (in case we're too early)
            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', injectStyles);
            }

            // Also inject after a delay for SPA hydration
            setTimeout(injectStyles, 500);
            setTimeout(injectStyles, 1500);
            setTimeout(injectStyles, 3000);

            if (!window.tubepodObserver) {
                var lastUrl = location.href;
                window.tubepodObserver = new MutationObserver(function() {
                    if (location.href !== lastUrl) {
                        lastUrl = location.href;
                        // Re-inject on navigation
                        setTimeout(injectStyles, 100);
                        setTimeout(injectStyles, 500);
                    }
                });
                window.tubepodObserver.observe(document.body || document.documentElement, { childList: true, subtree: true });
            }

            console.log('[TubePod] CSS injection setup complete');
        })();
        """
    }

    // MARK: - Light Mode CSS

    private var lightModeCSS: String {
        """
        /* ===========================================
           TubePod Light Mode - iPod-inspired UI
           Updated January 2026
           =========================================== */

        /* --- GLOBAL RESET --- */
        html, body, ytd-app, #content {
            background-color: #FFFFFF !important;
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif !important;
        }

        /* --- HIDE ALL THUMBNAILS & IMAGES --- */
        /* Target images by URL pattern (YouTube thumbnail URLs) */
        img[src*="ytimg.com"],
        img[src*="i.ytimg.com"],
        img[src*="yt3.ggpht.com"],
        img[src*="googleusercontent.com"] {
            display: none !important;
            visibility: hidden !important;
        }

        /* Target thumbnail containers */
        ytd-thumbnail,
        ytd-playlist-thumbnail,
        #thumbnail,
        a#thumbnail,
        .ytd-thumbnail,
        [id="thumbnail"],
        ytd-rich-grid-media #dismissible #thumbnail,
        ytd-rich-item-renderer #thumbnail {
            display: none !important;
            width: 0 !important;
            height: 0 !important;
            min-width: 0 !important;
            min-height: 0 !important;
            max-width: 0 !important;
            max-height: 0 !important;
            overflow: hidden !important;
            visibility: hidden !important;
        }

        /* Target yt-image component (newer YouTube) */
        yt-image,
        yt-image img,
        yt-img-shadow,
        yt-img-shadow img {
            display: none !important;
            visibility: hidden !important;
        }

        /* Except for player images */
        .ytp-videowall-still-image,
        .ytp-cued-thumbnail-overlay-image,
        #movie_player img,
        #player img {
            display: block !important;
            visibility: visible !important;
        }

        /* Hide channel avatars */
        #avatar-container,
        #avatar-link,
        yt-avatar-shape,
        #channel-thumbnail,
        .yt-spec-avatar-shape {
            display: none !important;
            width: 0 !important;
            height: 0 !important;
            visibility: hidden !important;
        }

        /* --- HIDE SHORTS COMPLETELY --- */
        ytd-rich-shelf-renderer[is-shorts],
        ytd-reel-shelf-renderer,
        ytd-reel-item-renderer,
        [is-shorts],
        ytd-shorts,
        ytd-mini-guide-entry-renderer[aria-label="Shorts"],
        ytd-guide-entry-renderer[title="Shorts"],
        a[title="Shorts"],
        ytd-guide-entry-renderer:has(a[title="Shorts"]) {
            display: none !important;
        }

        /* --- HIDE ADS & PROMOTIONS --- */
        ytd-ad-slot-renderer,
        ytd-in-feed-ad-layout-renderer,
        ytd-banner-promo-renderer,
        ytd-brand-video-shelf-renderer,
        ytd-brand-video-singleton-renderer,
        ytd-promoted-sparkles-web-renderer,
        #masthead-ad {
            display: none !important;
        }

        /* --- VIDEO ITEM LAYOUT (iPod List Style) --- */
        /* Fix grid to single column list */
        ytd-rich-grid-renderer {
            --ytd-rich-grid-items-per-row: 1 !important;
            --ytd-rich-grid-item-max-width: 100% !important;
            --ytd-rich-grid-item-margin: 0 !important;
        }

        #contents.ytd-rich-grid-renderer {
            display: flex !important;
            flex-direction: column !important;
            padding: 0 !important;
        }

        ytd-rich-grid-row {
            display: contents !important;
        }

        ytd-rich-grid-row #contents {
            display: contents !important;
        }

        /* Video item containers */
        ytd-rich-item-renderer {
            display: block !important;
            width: 100% !important;
            max-width: 100% !important;
            margin: 0 !important;
            padding: 0 !important;
        }

        ytd-rich-grid-media,
        #dismissible.ytd-rich-grid-media {
            display: flex !important;
            flex-direction: row !important;
            align-items: center !important;
            padding: 10px 16px !important;
            margin: 0 !important;
            border-bottom: 0.5px solid #E5E5EA !important;
            background-color: #FFFFFF !important;
            width: 100% !important;
            box-sizing: border-box !important;
            min-height: auto !important;
            height: auto !important;
        }

        /* Search result items */
        ytd-video-renderer,
        ytd-compact-video-renderer {
            display: flex !important;
            flex-direction: row !important;
            align-items: center !important;
            padding: 10px 16px !important;
            margin: 0 !important;
            border-bottom: 0.5px solid #E5E5EA !important;
            background-color: #FFFFFF !important;
            width: 100% !important;
            box-sizing: border-box !important;
        }

        /* Hover highlight */
        ytd-rich-grid-media:hover,
        #dismissible.ytd-rich-grid-media:hover,
        ytd-video-renderer:hover,
        ytd-compact-video-renderer:hover {
            background-color: #007AFF !important;
        }

        ytd-rich-grid-media:hover #video-title,
        ytd-rich-grid-media:hover #channel-name,
        ytd-rich-grid-media:hover #metadata-line,
        ytd-rich-grid-media:hover yt-formatted-string {
            color: #FFFFFF !important;
        }

        /* Details section - make it fill space */
        #details.ytd-rich-grid-media,
        #meta.ytd-rich-grid-media {
            flex: 1 !important;
            min-width: 0 !important;
            padding: 0 !important;
            margin: 0 !important;
        }

        /* --- TEXT STYLING --- */
        /* Video title */
        #video-title,
        #video-title-link,
        #video-title-link yt-formatted-string,
        h3.ytd-rich-grid-media,
        ytd-video-renderer #video-title {
            font-size: 14px !important;
            font-weight: 500 !important;
            color: #000000 !important;
            line-height: 1.3 !important;
            margin: 0 0 2px 0 !important;
            padding: 0 !important;
            display: block !important;
            white-space: nowrap !important;
            overflow: hidden !important;
            text-overflow: ellipsis !important;
        }

        /* Channel name */
        #channel-name,
        .ytd-channel-name,
        #text.ytd-channel-name,
        ytd-channel-name yt-formatted-string {
            font-size: 12px !important;
            font-weight: 400 !important;
            color: #8E8E93 !important;
        }

        /* Metadata (views, date) */
        #metadata,
        #metadata-line,
        .ytd-video-meta-block,
        span.ytd-video-meta-block {
            font-size: 11px !important;
            color: #8E8E93 !important;
        }

        /* Duration badge - position at right edge */
        ytd-thumbnail-overlay-time-status-renderer {
            display: block !important;
            position: absolute !important;
            right: 16px !important;
            top: 50% !important;
            transform: translateY(-50%) !important;
            background: #F2F2F7 !important;
            color: #000000 !important;
            font-size: 11px !important;
            font-weight: 500 !important;
            padding: 3px 8px !important;
            border-radius: 4px !important;
            font-family: -apple-system, "SF Mono", monospace !important;
        }

        /* Make items position relative for duration badge */
        ytd-rich-grid-media,
        ytd-video-renderer {
            position: relative !important;
        }

        /* --- HEADER CLEANUP --- */
        #masthead-container,
        ytd-masthead {
            background-color: #FFFFFF !important;
            border-bottom: 0.5px solid #D1D1D6 !important;
        }

        /* --- SIDEBAR --- */
        ytd-mini-guide-renderer,
        ytd-guide-renderer,
        #guide-content {
            background-color: #FFFFFF !important;
        }

        /* --- WATCH PAGE --- */
        /* Hide sidebar recommendations */
        #secondary,
        #related,
        ytd-watch-next-secondary-results-renderer {
            display: none !important;
        }

        /* Hide comments */
        ytd-comments#comments,
        #comments {
            display: none !important;
        }

        /* Hide merch/extras */
        ytd-merch-shelf-renderer,
        ytd-metadata-row-container-renderer {
            display: none !important;
        }

        /* Expand video player */
        #primary.ytd-watch-flexy {
            max-width: 100% !important;
            margin: 0 auto !important;
        }

        ytd-watch-flexy {
            background-color: #FFFFFF !important;
        }

        #above-the-fold {
            max-width: 100% !important;
        }

        /* Keep player controls visible (ToS compliance) */
        .ytp-chrome-bottom {
            opacity: 1 !important;
        }

        /* --- HOVER THUMBNAIL PREVIEW --- */
        /* Show thumbnail as floating preview on hover */
        ytd-rich-item-renderer:hover ytd-thumbnail,
        ytd-video-renderer:hover ytd-thumbnail {
            display: block !important;
            position: fixed !important;
            right: 24px !important;
            top: 50% !important;
            transform: translateY(-50%) !important;
            width: 300px !important;
            height: auto !important;
            min-width: 300px !important;
            min-height: 169px !important;
            max-width: 300px !important;
            max-height: none !important;
            z-index: 99999 !important;
            box-shadow: 0 12px 40px rgba(0, 0, 0, 0.25) !important;
            border-radius: 12px !important;
            overflow: hidden !important;
            pointer-events: none !important;
            background: #000 !important;
        }

        ytd-rich-item-renderer:hover ytd-thumbnail yt-image,
        ytd-video-renderer:hover ytd-thumbnail yt-image,
        ytd-rich-item-renderer:hover ytd-thumbnail img,
        ytd-video-renderer:hover ytd-thumbnail img {
            display: block !important;
            width: 100% !important;
            height: auto !important;
            min-width: 100% !important;
            min-height: auto !important;
            max-width: 100% !important;
            max-height: none !important;
        }

        /* Hide overlays on preview thumbnail */
        ytd-rich-item-renderer:hover ytd-thumbnail ytd-thumbnail-overlay-toggle-button-renderer,
        ytd-video-renderer:hover ytd-thumbnail ytd-thumbnail-overlay-toggle-button-renderer,
        ytd-rich-item-renderer:hover ytd-thumbnail #hover-overlays,
        ytd-video-renderer:hover ytd-thumbnail #hover-overlays {
            display: none !important;
        }
        """
    }

    // MARK: - Dark Mode CSS

    private var darkModeCSS: String {
        """
        /* ===========================================
           TubePod Dark Mode
           Updated January 2026
           =========================================== */

        /* --- GLOBAL RESET --- */
        html, body, ytd-app, #content {
            background-color: #000000 !important;
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif !important;
            color: #FFFFFF !important;
        }

        /* --- HIDE ALL THUMBNAILS & IMAGES --- */
        ytd-thumbnail,
        ytd-thumbnail *,
        yt-image,
        yt-image *,
        .yt-thumbnail-view-model--medium,
        ytd-playlist-thumbnail,
        #thumbnail,
        a#thumbnail,
        #dismissible ytd-thumbnail,
        ytd-rich-grid-media ytd-thumbnail,
        ytd-video-renderer ytd-thumbnail,
        ytd-rich-item-renderer ytd-thumbnail {
            display: none !important;
            width: 0 !important;
            height: 0 !important;
            min-width: 0 !important;
            min-height: 0 !important;
            max-width: 0 !important;
            max-height: 0 !important;
            overflow: hidden !important;
        }

        /* Hide channel avatars */
        #avatar-container,
        #avatar-link,
        yt-avatar-shape,
        #channel-thumbnail.ytd-video-renderer,
        yt-img-shadow:not(.ytp-videowall-still-image):not([class*="player"]):not([class*="ytp"]) {
            display: none !important;
            width: 0 !important;
            height: 0 !important;
        }

        /* --- HIDE SHORTS COMPLETELY --- */
        ytd-rich-shelf-renderer[is-shorts],
        ytd-reel-shelf-renderer,
        ytd-reel-item-renderer,
        [is-shorts],
        ytd-shorts,
        ytd-mini-guide-entry-renderer[aria-label="Shorts"],
        ytd-guide-entry-renderer[title="Shorts"],
        a[title="Shorts"],
        ytd-guide-entry-renderer:has(a[title="Shorts"]) {
            display: none !important;
        }

        /* --- HIDE ADS & PROMOTIONS --- */
        ytd-ad-slot-renderer,
        ytd-in-feed-ad-layout-renderer,
        ytd-banner-promo-renderer,
        ytd-brand-video-shelf-renderer,
        ytd-brand-video-singleton-renderer,
        ytd-promoted-sparkles-web-renderer,
        #masthead-ad {
            display: none !important;
        }

        /* --- VIDEO ITEM LAYOUT (iPod List Style) --- */
        ytd-rich-item-renderer,
        ytd-video-renderer,
        ytd-compact-video-renderer {
            display: flex !important;
            flex-direction: column !important;
            padding: 12px 16px !important;
            margin: 0 !important;
            border-bottom: 0.5px solid #38383A !important;
            background-color: #000000 !important;
            width: 100% !important;
            box-sizing: border-box !important;
        }

        /* Hover highlight */
        ytd-rich-item-renderer:hover,
        ytd-video-renderer:hover,
        ytd-compact-video-renderer:hover {
            background-color: rgba(52, 120, 246, 0.15) !important;
        }

        /* Fix grid to single column list */
        ytd-rich-grid-renderer {
            --ytd-rich-grid-items-per-row: 1 !important;
        }

        ytd-rich-grid-row,
        ytd-rich-grid-row #contents {
            display: contents !important;
        }

        ytd-rich-item-renderer {
            width: 100% !important;
            max-width: 100% !important;
        }

        /* --- TEXT STYLING --- */
        /* Video title */
        #video-title,
        #video-title-link,
        #video-title-link yt-formatted-string,
        h3.ytd-rich-grid-media,
        ytd-video-renderer #video-title {
            font-size: 15px !important;
            font-weight: 500 !important;
            color: #FFFFFF !important;
            line-height: 1.35 !important;
            margin-bottom: 4px !important;
            display: block !important;
        }

        /* Channel name */
        #channel-name,
        .ytd-channel-name,
        #text.ytd-channel-name,
        ytd-channel-name yt-formatted-string {
            font-size: 13px !important;
            font-weight: 400 !important;
            color: #A1A1A6 !important;
        }

        /* Metadata (views, date) */
        #metadata,
        #metadata-line,
        .ytd-video-meta-block,
        span.ytd-video-meta-block {
            font-size: 12px !important;
            color: #8E8E93 !important;
        }

        /* Duration badge */
        ytd-thumbnail-overlay-time-status-renderer {
            display: inline-block !important;
            position: relative !important;
            background: #2C2C2E !important;
            color: #FFFFFF !important;
            font-size: 11px !important;
            font-weight: 500 !important;
            padding: 2px 6px !important;
            border-radius: 4px !important;
            margin-left: 8px !important;
            vertical-align: middle !important;
        }

        /* --- HEADER CLEANUP --- */
        #masthead-container,
        ytd-masthead {
            background-color: #000000 !important;
            border-bottom: 0.5px solid #38383A !important;
        }

        /* --- SIDEBAR --- */
        ytd-mini-guide-renderer,
        ytd-guide-renderer,
        #guide-content {
            background-color: #000000 !important;
        }

        /* --- WATCH PAGE --- */
        #secondary,
        #related,
        ytd-watch-next-secondary-results-renderer {
            display: none !important;
        }

        ytd-comments#comments,
        #comments {
            display: none !important;
        }

        ytd-merch-shelf-renderer,
        ytd-metadata-row-container-renderer {
            display: none !important;
        }

        #primary.ytd-watch-flexy {
            max-width: 100% !important;
            margin: 0 auto !important;
        }

        ytd-watch-flexy {
            background-color: #000000 !important;
        }

        #above-the-fold {
            max-width: 100% !important;
        }

        .ytp-chrome-bottom {
            opacity: 1 !important;
        }

        /* --- HOVER THUMBNAIL PREVIEW --- */
        ytd-rich-item-renderer:hover ytd-thumbnail,
        ytd-video-renderer:hover ytd-thumbnail {
            display: block !important;
            position: fixed !important;
            right: 24px !important;
            top: 50% !important;
            transform: translateY(-50%) !important;
            width: 300px !important;
            height: auto !important;
            min-width: 300px !important;
            min-height: 169px !important;
            max-width: 300px !important;
            max-height: none !important;
            z-index: 99999 !important;
            box-shadow: 0 12px 40px rgba(0, 0, 0, 0.6) !important;
            border-radius: 12px !important;
            overflow: hidden !important;
            pointer-events: none !important;
            background: #000 !important;
        }

        ytd-rich-item-renderer:hover ytd-thumbnail yt-image,
        ytd-video-renderer:hover ytd-thumbnail yt-image,
        ytd-rich-item-renderer:hover ytd-thumbnail img,
        ytd-video-renderer:hover ytd-thumbnail img {
            display: block !important;
            width: 100% !important;
            height: auto !important;
            min-width: 100% !important;
            min-height: auto !important;
            max-width: 100% !important;
            max-height: none !important;
        }

        ytd-rich-item-renderer:hover ytd-thumbnail ytd-thumbnail-overlay-toggle-button-renderer,
        ytd-video-renderer:hover ytd-thumbnail ytd-thumbnail-overlay-toggle-button-renderer,
        ytd-rich-item-renderer:hover ytd-thumbnail #hover-overlays,
        ytd-video-renderer:hover ytd-thumbnail #hover-overlays {
            display: none !important;
        }
        """
    }
}
