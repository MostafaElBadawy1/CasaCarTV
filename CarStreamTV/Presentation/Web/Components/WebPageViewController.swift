import UIKit
import WebKit

/// Holds the web view in a view controller so its keyboard and menus work.
final class WebPageViewController: UIViewController {
    func attach(_ page: WKWebView) {
        guard page.superview !== view else { return }
        page.removeFromSuperview()
        page.translatesAutoresizingMaskIntoConstraints = true
        page.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        page.frame = view.bounds
        page.isUserInteractionEnabled = true
        view.addSubview(page)
    }
}
