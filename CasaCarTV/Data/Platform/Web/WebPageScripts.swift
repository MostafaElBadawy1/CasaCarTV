import CoreGraphics

/// JavaScript that controls video and scrolling inside a page.
enum WebPageScripts {
    static let togglePlayPause = """
    (function() {
        var videos = Array.from(document.querySelectorAll('video'));
        var v = videos.find(x => x.readyState > 0) || videos[0];
        if (!v) return 'none';
        if (v.paused) { v.play().catch(function(){}); return 'playing'; }
        else { v.pause(); return 'paused'; }
    })();
    """

    static let pauseAll = """
    document.querySelectorAll('video, audio').forEach(function(m){ try { m.pause(); } catch(e){} });
    """

    static func seek(by seconds: Double) -> String {
        """
        (function() {
            var videos = Array.from(document.querySelectorAll('video'));
            var v = videos.find(x => x.readyState > 0) || videos[0];
            if (v && isFinite(v.currentTime)) {
                v.currentTime = Math.max(0, v.currentTime + (\(seconds)));
            }
        })();
        """
    }

    static func scroll(by deltaY: CGFloat) -> String {
        """
        (function() {
            var dy = \(deltaY);
            window.scrollBy({ top: dy, behavior: 'smooth' });
            var scroller = document.scrollingElement || document.documentElement || document.body;
            if (scroller) scroller.scrollTop += dy;
        })();
        """
    }
}
