import SwiftUI
import WebKit

/// Shows the shared web view, which moves between the phone and the car screen.
struct WebPageHost: UIViewControllerRepresentable {
    let webView: WKWebView

    func makeUIViewController(context: Context) -> WebPageViewController { WebPageViewController() }

    func updateUIViewController(_ controller: WebPageViewController, context: Context) {
        controller.attach(webView)
    }
}
