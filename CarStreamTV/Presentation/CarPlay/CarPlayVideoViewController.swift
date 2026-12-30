import AVFoundation
import Combine
import UIKit
import WebKit

/// Fills the car screen with the playing stream or the web page sent from the phone.
@MainActor
final class CarPlayVideoViewController: UIViewController {
    private let player: StreamPlayerManager
    private let webApps: WebAppsManager
    private let store: AppStore
    private let settings: AppSettings
    private let imageCache: ImageCache

    private let videoContainer = UIView()
    private let playerLayer = AVPlayerLayer()
    private let idleView = CarPlayIdleView()
    private let banner = CarPlayInfoBanner()
    private let statusView = CarPlayStatusView()
    private var cancellables = Set<AnyCancellable>()

    init(container: AppContainer) {
        player = container.player
        webApps = container.webApps
        store = container.store
        settings = container.settings
        imageCache = container.imageCache
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        videoContainer.backgroundColor = .black
        videoContainer.clipsToBounds = true
        view.addSubview(videoContainer)
        playerLayer.player = player.player
        videoContainer.layer.addSublayer(playerLayer)
        [idleView, banner, statusView].forEach(videoContainer.addSubview)
        activateConstraints()
        bindPlayer()
        bindScreen()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutVideo()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        layoutVideo()
    }

    /// Briefly names what's on screen.
    func showInfo() {
        if webApps.isProjectedToCarPlay {
            banner.update(.init(
                title: webApps.currentTitle.nilIfBlank ?? "Web",
                detail: URL(string: webApps.currentURLString)?.host() ?? "",
                symbol: "globe",
                badge: webApps.isVideoZoomed ? "ZOOM" : nil
            ))
        } else if player.currentItem == nil {
            return
        }
        banner.flash()
    }

    // MARK: - Layout

    /// Starts the video after CarPlay's dock when asked to. Only side insets count, so the picture
    /// doesn't jump when the top bar hides.
    private func layoutVideo() {
        let insets = view.safeAreaInsets
        videoContainer.frame = settings.avoidCarPlayDock
            ? view.bounds.inset(by: UIEdgeInsets(top: 0, left: insets.left, bottom: 0, right: insets.right))
            : view.bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = videoContainer.bounds
        CATransaction.commit()
    }

    private func activateConstraints() {
        NSLayoutConstraint.activate([
            idleView.centerXAnchor.constraint(equalTo: videoContainer.centerXAnchor),
            idleView.centerYAnchor.constraint(equalTo: videoContainer.centerYAnchor, constant: 12),
            idleView.widthAnchor.constraint(lessThanOrEqualTo: videoContainer.widthAnchor, constant: -40),
            banner.leadingAnchor.constraint(equalTo: videoContainer.leadingAnchor, constant: 14),
            banner.trailingAnchor.constraint(lessThanOrEqualTo: videoContainer.trailingAnchor, constant: -76),
            banner.bottomAnchor.constraint(equalTo: videoContainer.bottomAnchor, constant: -14),
            statusView.centerXAnchor.constraint(equalTo: videoContainer.centerXAnchor),
            statusView.centerYAnchor.constraint(equalTo: videoContainer.centerYAnchor),
            statusView.widthAnchor.constraint(lessThanOrEqualTo: videoContainer.widthAnchor, multiplier: 0.8)
        ])
    }

    // MARK: - State

    private func bindPlayer() {
        player.$currentItem.receive(on: RunLoop.main).sink { [weak self] _ in self?.showCurrentItem() }.store(in: &cancellables)
        player.$currentEPG.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateBanner() }.store(in: &cancellables)
        player.$currentTimeSeconds.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateProgress() }.store(in: &cancellables)
        player.$status
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                guard let self, !webApps.isProjectedToCarPlay else { return }
                statusView.update(status)
                if status == .paused { banner.flash() }
            }
            .store(in: &cancellables)
        player.$videoGravity
            .receive(on: RunLoop.main)
            .sink { [weak self] gravity in
                self?.playerLayer.videoGravity = gravity
                self?.updateBanner()
                self?.showInfo()
            }
            .store(in: &cancellables)
    }

    private func bindScreen() {
        store.$catalog.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateIdleText() }.store(in: &cancellables)
        settings.$avoidCarPlayDock
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in UIView.animate(withDuration: 0.2) { self?.layoutVideo() } }
            .store(in: &cancellables)
        webApps.$isProjectedToCarPlay
            .receive(on: RunLoop.main)
            .sink { [weak self] isProjected in self?.setWebPage(visible: isProjected) }
            .store(in: &cancellables)
    }

    private func setWebPage(visible: Bool) {
        playerLayer.isHidden = visible
        guard visible else {
            if let page = webApps.loadedWebViewIfAny, page.superview === videoContainer { page.removeFromSuperview() }
            showCurrentItem()
            statusView.update(player.status)
            return
        }
        idleView.isHidden = true
        statusView.isHidden = true
        let page = webApps.webView
        page.removeFromSuperview()
        page.translatesAutoresizingMaskIntoConstraints = true
        page.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        page.frame = videoContainer.bounds
        videoContainer.insertSubview(page, at: 0)
        showInfo()
    }

    private func showCurrentItem() {
        guard !webApps.isProjectedToCarPlay else { return }
        idleView.isHidden = player.currentItem != nil
        guard let item = player.currentItem else {
            banner.hideNow()
            statusView.isHidden = true
            updateIdleText()
            return
        }
        updateBanner()
        banner.flash()
        loadLogo(for: item)
    }

    private func updateBanner() {
        guard !webApps.isProjectedToCarPlay, let item = player.currentItem else { return }
        let program = player.currentEPG
        banner.update(.init(
            title: item.title,
            detail: program.map { "\($0.title), \($0.timeRangeText)" } ?? item.subtitle ?? item.categoryName,
            symbol: item.isLive ? "tv.fill" : "film.fill",
            badge: player.videoGravity == .resizeAspectFill ? "FILL" : "FIT",
            isLive: item.isLive,
            progress: program?.progress
        ))
        updateProgress()
        loadLogo(for: item)
    }

    private func updateProgress() {
        guard !webApps.isProjectedToCarPlay, let item = player.currentItem, !item.isLive, player.durationSeconds > 1 else { return }
        banner.setProgress(player.currentTimeSeconds / player.durationSeconds)
    }

    private func updateIdleText() {
        idleView.detail = store.activeProfile.map { "\($0.name), \(store.catalog.liveChannels.count) channels" }
            ?? "Tap Web for YouTube, or add a playlist on your iPhone"
    }

    private func loadLogo(for item: MediaItem) {
        guard let url = item.logoURL else { return }
        let scale = max(traitCollection.displayScale, 2)
        Task { [weak self, imageCache] in
            guard let image = await imageCache.image(for: url, targetSize: CGSize(width: 44, height: 44), scale: scale),
                  let self, player.currentItem?.id == item.id, !webApps.isProjectedToCarPlay else { return }
            banner.setLogo(image)
        }
    }
}
