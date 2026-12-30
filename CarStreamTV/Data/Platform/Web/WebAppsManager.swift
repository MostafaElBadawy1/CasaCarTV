import Combine
import Foundation
import UIKit
import WebKit

/// Manages a lazily-created, persistent-login `WKWebView` that only initializes WebKit
/// when the user opens a website — keeping cold launch and IPTV playback lightweight and crash-free.
@MainActor
final class WebAppsManager: NSObject, ObservableObject {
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

        videoZoom.install(in: config)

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

    /// Set by the container. A page can only move to the car screen while there is one.
    var isCarPlayConnected: () -> Bool = { false }
    /// Set by the container. Stops the stream player so two videos never play at once.
    var willTakeCarScreen: () -> Void = {}

    private let bookmarkStorage: BookmarkStorage
    private let typist = WebPageTypist()
    private lazy var videoZoom = WebVideoZoom { [weak self] in self?.isVideoZoomed = false }
    private var cancellables = Set<AnyCancellable>()

    init(bookmarkStorage: BookmarkStorage) {
        self.bookmarkStorage = bookmarkStorage
        super.init()
        customBookmarks = bookmarkStorage.load()
    }

    // MARK: - Navigation & Bookmarks

    func open(bookmark: WebAppBookmark, projectImmediately: Bool = false) {
        open(urlString: bookmark.urlString, titleHint: bookmark.name, projectImmediately: projectImmediately)
    }

    func open(urlString raw: String, titleHint: String? = nil, projectImmediately: Bool = false) {
        guard let url = WebAddress.url(from: raw) else { return }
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
        guard let url = WebAddress.url(from: urlString) else { return }
        let bookmark = WebAppBookmark(
            id: "custom_\(UUID().uuidString)",
            name: name.nilIfBlank ?? (url.host() ?? "Website"),
            urlString: url.absoluteString,
            symbolName: "globe",
            isBuiltIn: false
        )
        customBookmarks.append(bookmark)
        bookmarkStorage.save(customBookmarks)
    }

    func deleteCustomBookmark(_ bookmark: WebAppBookmark) {
        customBookmarks.removeAll { $0.id == bookmark.id }
        bookmarkStorage.save(customBookmarks)
    }

    // MARK: - CarPlay Projection Control

    func sendToCarPlay() {
        guard isCarPlayConnected() else { return }
        willTakeCarScreen()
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

    // MARK: - Typing

    /// Types into the page from the phone while the page is on the car screen.
    ///
    /// Order matters: a field the user already selected wins, then the site's own search,
    /// and only then a guess at the page's search box.
    func typeOnPage(_ text: String) async -> WebTypingResult {
        guard let webView = _webView, let text = text.nilIfBlank else { return .noField }
        let focused = await typist.type(text, in: webView, target: .focusedField)
        guard focused == .noField else { return focused }
        if let page = webView.url, let results = SiteSearch.resultsURL(for: text, on: page) {
            webView.load(URLRequest(url: results))
            return .searchedSite
        }
        return await typist.type(text, in: webView, target: .anyField)
    }

    // MARK: - Media Controls

    func togglePlayPause() {
        guard let wv = _webView else { return }
        wv.evaluateJavaScript(WebPageScripts.togglePlayPause) { [weak self] result, _ in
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
        wv.evaluateJavaScript(WebPageScripts.pauseAll, completionHandler: nil)
        isWebVideoPaused = true
    }

    func seek(by seconds: Double) {
        guard let wv = _webView else { return }
        wv.evaluateJavaScript(WebPageScripts.seek(by: seconds), completionHandler: nil)
    }

    func toggleFullscreenVideoFocus() {
        setVideoZoomed(!isVideoZoomed)
    }

    /// The button follows the page: it only says "zoomed" once a video really fills the screen.
    private func setVideoZoomed(_ zoomed: Bool) {
        guard let webView = _webView else { return }
        guard zoomed else {
            isVideoZoomed = false
            Task { await videoZoom.stop(in: webView) }
            return
        }
        Task { isVideoZoomed = await videoZoom.start(in: webView) }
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
            wv.evaluateJavaScript(WebPageScripts.scroll(by: deltaY), completionHandler: nil)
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
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation?) {
        isVideoZoomed = false
    }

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
