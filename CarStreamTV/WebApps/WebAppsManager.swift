import Combine
import Foundation
import UIKit
import WebKit

struct WebAppBookmark: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var urlString: String
    var symbolName: String
    var accentName: String
    var isBuiltIn: Bool

    static let builtInApps: [WebAppBookmark] = [
        WebAppBookmark(
            id: "builtin_youtube",
            name: "YouTube",
            urlString: "https://m.youtube.com",
            symbolName: "play.rectangle.fill",
            accentName: "red",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_netflix",
            name: "Netflix",
            urlString: "https://www.netflix.com",
            symbolName: "sparkles.tv.fill",
            accentName: "red",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_twitch",
            name: "Twitch",
            urlString: "https://m.twitch.tv",
            symbolName: "gamecontroller.fill",
            accentName: "purple",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_kick",
            name: "Kick",
            urlString: "https://kick.com",
            symbolName: "bolt.tv.fill",
            accentName: "green",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_plex",
            name: "Plex Web",
            urlString: "https://app.plex.tv/desktop",
            symbolName: "play.square.stack.fill",
            accentName: "orange",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_vimeo",
            name: "Vimeo",
            urlString: "https://vimeo.com",
            symbolName: "video.fill",
            accentName: "cyan",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_dailymotion",
            name: "Dailymotion",
            urlString: "https://www.dailymotion.com",
            symbolName: "film.circle.fill",
            accentName: "blue",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_google",
            name: "Web Search",
            urlString: "https://www.google.com",
            symbolName: "globe",
            accentName: "teal",
            isBuiltIn: true
        )
    ]
}

/// Manages a lazily-created, persistent-login `WKWebView` that only initializes WebKit
/// when the user opens a website — keeping cold launch and IPTV playback lightweight and crash-free.
@MainActor
final class WebAppsManager: NSObject, ObservableObject {
    static let shared = WebAppsManager()

    private var _webView: WKWebView?

    var webView: WKWebView {
        if let existing = _webView {
            return existing
        }
        let config = WKWebViewConfiguration()
        // Persistent website data store caches cookies, localStorage, and logins across app restarts.
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = true
        wv.backgroundColor = .black
        wv.scrollView.backgroundColor = .black
        wv.scrollView.isScrollEnabled = true
        wv.scrollView.bounces = true
        wv.scrollView.alwaysBounceVertical = true
        wv.scrollView.contentInsetAdjustmentBehavior = .automatic
        wv.isUserInteractionEnabled = true
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = self
        wv.uiDelegate = self
        _webView = wv
        observeWebView(wv)
        return wv
    }

    var loadedWebViewIfAny: WKWebView? { _webView }

    @Published var isProjectedToCarPlay: Bool = false
    @Published var hasLoadedPage: Bool = false
    @Published var currentTitle: String = ""
    @Published var currentURLString: String = ""
    @Published var isLoading: Bool = false
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var isWebVideoPaused: Bool = false
    @Published var isVideoZoomed: Bool = false
    @Published var customBookmarks: [WebAppBookmark] = []

    var allBookmarks: [WebAppBookmark] {
        WebAppBookmark.builtInApps + customBookmarks
    }

    private let customBookmarksKey = "carstreamtv.webBookmarks.v1"
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        loadCustomBookmarks()
    }

    // MARK: - Navigation & Bookmarks

    func open(bookmark: WebAppBookmark, projectImmediately: Bool = false) {
        open(urlString: bookmark.urlString, titleHint: bookmark.name, projectImmediately: projectImmediately)
    }

    func open(urlString raw: String, titleHint: String? = nil, projectImmediately: Bool = false) {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if !cleaned.lowercased().hasPrefix("http://") && !cleaned.lowercased().hasPrefix("https://") {
            if cleaned.contains(".") && !cleaned.contains(" ") {
                cleaned = "https://" + cleaned
            } else {
                let encoded = cleaned.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cleaned
                cleaned = "https://www.google.com/search?q=\(encoded)"
            }
        }

        guard let url = URL(string: cleaned) else { return }
        hasLoadedPage = true
        isVideoZoomed = false
        if let titleHint, currentTitle.isEmpty {
            currentTitle = titleHint
        }
        currentURLString = url.absoluteString
        webView.load(URLRequest(url: url))

        if projectImmediately {
            sendToCarPlay()
        }
    }

    func addCustomBookmark(name: String, urlString: String) {
        var cleaned = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.lowercased().hasPrefix("http://") && !cleaned.lowercased().hasPrefix("https://") {
            cleaned = "https://" + cleaned
        }
        let bookmark = WebAppBookmark(
            id: "custom_\(UUID().uuidString)",
            name: name.nilIfBlank ?? (URL(string: cleaned)?.host ?? "Website"),
            urlString: cleaned,
            symbolName: "globe",
            accentName: "cyan",
            isBuiltIn: false
        )
        customBookmarks.append(bookmark)
        saveCustomBookmarks()
    }

    func deleteCustomBookmark(_ bookmark: WebAppBookmark) {
        customBookmarks.removeAll { $0.id == bookmark.id }
        saveCustomBookmarks()
    }

    private func loadCustomBookmarks() {
        if let data = UserDefaults.standard.data(forKey: customBookmarksKey),
           let decoded = try? JSONDecoder().decode([WebAppBookmark].self, from: data) {
            customBookmarks = decoded
        }
    }

    private func saveCustomBookmarks() {
        if let data = try? JSONEncoder().encode(customBookmarks) {
            UserDefaults.standard.set(data, forKey: customBookmarksKey)
        }
    }

    // MARK: - CarPlay Projection Control

    func sendToCarPlay() {
        if StreamPlayerManager.shared.currentItem != nil {
            StreamPlayerManager.shared.stop()
        }
        isProjectedToCarPlay = true
    }

    func bringBackToPhone(pauseWebVideo: Bool = false) {
        if pauseWebVideo {
            pauseVideo()
        }
        if isVideoZoomed {
            setVideoZoomed(false)
        }
        isProjectedToCarPlay = false
    }

    func closeWebSession() {
        pauseVideo()
        if isVideoZoomed {
            setVideoZoomed(false)
        }
        isProjectedToCarPlay = false
        hasLoadedPage = false
        currentTitle = ""
        currentURLString = ""
        _webView?.loadHTMLString("<html><body style='background:#000;'></body></html>", baseURL: nil)
    }

    func clearSavedLogins() async {
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types)
        await store.removeData(ofTypes: types, for: records)
    }

    // MARK: - JavaScript HTML5 Media Controls

    func togglePlayPause() {
        guard let wv = _webView else { return }
        let js = """
        (function() {
            var videos = Array.from(document.querySelectorAll('video'));
            var v = videos.find(x => x.readyState > 0) || videos[0];
            if (!v) return 'none';
            if (v.paused) { v.play().catch(function(){}); return 'playing'; }
            else { v.pause(); return 'paused'; }
        })();
        """
        wv.evaluateJavaScript(js) { [weak self] result, _ in
            let state = result as? String
            Task { @MainActor [weak self] in
                if let state {
                    self?.isWebVideoPaused = (state == "paused")
                }
            }
        }
    }

    func pauseVideo() {
        guard let wv = _webView else { return }
        let js = "document.querySelectorAll('video, audio').forEach(function(m){ try { m.pause(); } catch(e){} });"
        wv.evaluateJavaScript(js, completionHandler: nil)
        isWebVideoPaused = true
    }

    func seek(by seconds: Double) {
        guard let wv = _webView else { return }
        let js = """
        (function() {
            var videos = Array.from(document.querySelectorAll('video'));
            var v = videos.find(x => x.readyState > 0) || videos[0];
            if (v && isFinite(v.currentTime)) {
                v.currentTime = Math.max(0, v.currentTime + (\(seconds)));
            }
        })();
        """
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func toggleFullscreenVideoFocus() {
        setVideoZoomed(!isVideoZoomed)
    }

    func setVideoZoomed(_ zoomed: Bool) {
        isVideoZoomed = zoomed
        guard let wv = _webView else { return }
        let js: String
        if zoomed {
            js = """
            (function() {
                var old = document.getElementById('carstream-video-zoom-style');
                if (old) old.remove();
                var v = Array.from(document.querySelectorAll('video')).find(x => x.readyState > 0) || document.querySelector('video');
                if (!v) return;
                v.setAttribute('data-carstream-zoom', '1');
                var style = document.createElement('style');
                style.id = 'carstream-video-zoom-style';
                style.textContent = `
                    html, body { overflow: hidden !important; background: #000 !important; }
                    video[data-carstream-zoom="1"] {
                        position: fixed !important;
                        top: 0 !important; left: 0 !important;
                        width: 100vw !important; height: 100vh !important;
                        max-width: 100vw !important; max-height: 100vh !important;
                        object-fit: contain !important;
                        z-index: 2147483647 !important;
                        background: #000 !important;
                    }
                `;
                document.head.appendChild(style);
            })();
            """
        } else {
            js = """
            (function() {
                var old = document.getElementById('carstream-video-zoom-style');
                if (old) old.remove();
                document.documentElement.style.overflow = '';
                document.body.style.overflow = '';
                document.querySelectorAll('video[data-carstream-zoom="1"]').forEach(function(v){
                    v.removeAttribute('data-carstream-zoom');
                });
            })();
            """
        }
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func scrollPage(deltaY: CGFloat) {
        guard let wv = _webView else { return }
        // Scroll natively via UIScrollView first (works reliably on m.youtube.com & all sites)
        let sv = wv.scrollView
        let maxOffsetY = max(0, sv.contentSize.height - sv.bounds.height + sv.adjustedContentInset.bottom)
        let targetY = min(max(-sv.adjustedContentInset.top, sv.contentOffset.y + deltaY), maxOffsetY)
        if abs(targetY - sv.contentOffset.y) > 1 {
            sv.setContentOffset(CGPoint(x: sv.contentOffset.x, y: targetY), animated: true)
        } else {
            // Fallback for single-page apps with inner scroll containers
            let js = """
            (function() {
                var dy = \(deltaY);
                window.scrollBy({ top: dy, behavior: 'smooth' });
                var scroller = document.scrollingElement || document.documentElement || document.body;
                if (scroller) scroller.scrollTop += dy;
            })();
            """
            wv.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    func reload() {
        _webView?.reload()
    }

    func goBack() {
        if let wv = _webView, wv.canGoBack { wv.goBack() }
    }

    func goForward() {
        if let wv = _webView, wv.canGoForward { wv.goForward() }
    }

    // MARK: - Observers

    private func observeWebView(_ wv: WKWebView) {
        cancellables.removeAll()

        wv.publisher(for: \.title)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] title in
                guard let self, let title, !title.isEmpty else { return }
                self.currentTitle = title
            }
            .store(in: &cancellables)

        wv.publisher(for: \.url)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] url in
                guard let self, let url, url.absoluteString != "about:blank" else { return }
                self.currentURLString = url.absoluteString
            }
            .store(in: &cancellables)

        wv.publisher(for: \.isLoading)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                self?.isLoading = loading
            }
            .store(in: &cancellables)

        wv.publisher(for: \.canGoBack)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] val in
                self?.canGoBack = val
            }
            .store(in: &cancellables)

        wv.publisher(for: \.canGoForward)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] val in
                self?.canGoForward = val
            }
            .store(in: &cancellables)
    }
}

// MARK: - WKNavigationDelegate & WKUIDelegate

extension WebAppsManager: WKNavigationDelegate, WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}
