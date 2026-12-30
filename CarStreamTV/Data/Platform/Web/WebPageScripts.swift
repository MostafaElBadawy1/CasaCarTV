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

    static let zoomVideo = """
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

    static let unzoomVideo = """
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
