import WebKit

/// Fills a page with its video, and reports when the page no longer has one to show.
///
/// The script runs in its own content world, so the page can't see it or send its messages.
@MainActor
final class WebVideoZoom: NSObject {
    private static let messageName = "videoZoomEnded"
    private let world = WKContentWorld.world(name: "VideoZoom")
    private let onEnd: () -> Void

    init(onEnd: @escaping () -> Void) {
        self.onEnd = onEnd
    }

    func install(in configuration: WKWebViewConfiguration) {
        configuration.userContentController.add(self, contentWorld: world, name: Self.messageName)
    }

    /// Returns whether a video now fills the page.
    func start(in webView: WKWebView) async -> Bool {
        await run(Self.startScript, in: webView)
    }

    func stop(in webView: WKWebView) async {
        _ = await run("if (window.videoZoom) window.videoZoom.stop(); return false;", in: webView)
    }

    private func run(_ script: String, in webView: WKWebView) async -> Bool {
        let result = try? await webView.callAsyncJavaScript(script, contentWorld: world)
        return result as? Bool ?? false
    }

    /// Sites swap or hide their video without loading a new page, so the script keeps checking.
    private static let startScript = """
    if (window.videoZoom) window.videoZoom.stop();
    const mark = 'data-carstream-zoom';
    const pathMark = 'data-carstream-zoom-path';
    const isShown = v => v.getClientRects().length > 0;
    const area = v => v.clientWidth * v.clientHeight;
    const pick = () => {
        const shown = Array.from(document.querySelectorAll('video')).filter(isShown);
        return shown.find(v => v.hasAttribute(mark))
            || shown.sort((a, b) => (!b.paused - !a.paused) || (area(b) - area(a)))[0];
    };
    const clear = () => [mark, pathMark].forEach(name =>
        document.querySelectorAll('[' + name + ']').forEach(e => e.removeAttribute(name)));
    const sync = () => {
        const video = pick();
        if (!video) { clear(); return false; }
        if (!video.hasAttribute(mark)) { clear(); video.setAttribute(mark, ''); }
        document.documentElement.setAttribute(mark, '');
        for (let e = video.parentElement; e && e !== document.body; e = e.parentElement) {
            if (!e.hasAttribute(pathMark)) e.setAttribute(pathMark, '');
        }
        return true;
    };
    if (!sync()) return false;
    const style = document.createElement('style');
    style.textContent = `
        html[data-carstream-zoom], html[data-carstream-zoom] body {
            overflow: hidden !important; background: #000 !important;
        }
        html[data-carstream-zoom] body * { visibility: hidden !important; }
        /* A shifted, faded or clipped container would do the same to the video inside it. */
        html[data-carstream-zoom] body [data-carstream-zoom-path] {
            transform: none !important; translate: none !important; scale: none !important; rotate: none !important;
            perspective: none !important; filter: none !important; backdrop-filter: none !important;
            clip-path: none !important; contain: none !important; container-type: normal !important;
            will-change: auto !important; overflow: visible !important;
            opacity: 1 !important; transition: none !important; animation: none !important;
        }
        html[data-carstream-zoom] body video[data-carstream-zoom] {
            visibility: visible !important; opacity: 1 !important; transition: none !important;
            position: fixed !important; inset: 0 !important; margin: 0 !important; transform: none !important;
            width: 100vw !important; height: 100vh !important;
            max-width: none !important; max-height: none !important;
            object-fit: contain !important; z-index: 2147483647 !important; background: #000 !important;
        }`;
    document.head.appendChild(style);
    let misses = 0;
    const timer = setInterval(() => {
        misses = sync() ? 0 : misses + 1;
        if (misses < 4) return;
        window.videoZoom.stop();
        window.webkit.messageHandlers.\(messageName).postMessage(null);
    }, 300);
    window.videoZoom = {
        stop() { clearInterval(timer); clear(); style.remove(); window.videoZoom = null; }
    };
    return true;
    """
}

extension WebVideoZoom: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        onEnd()
    }
}
