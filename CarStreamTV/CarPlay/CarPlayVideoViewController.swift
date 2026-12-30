import AVFoundation
import CarPlay
import Combine
import UIKit
import WebKit

/// Root view controller installed into CarPlay's `CPWindow`.
/// Renders either:
/// - Xtream / M3U video via hardware-accelerated `AVPlayerLayer`, OR
/// - Projected Web Apps (YouTube, Twitch, websites) via the shared persistent-login `WKWebView`.
/// Supports starting video cleanly after the CarPlay sidebar dock (`avoidCarPlayDock`).
@MainActor
final class CarPlayVideoViewController: UIViewController {

    private let playerManager = StreamPlayerManager.shared
    private let webAppsManager = WebAppsManager.shared
    private let store = AppStore.shared

    private let videoContainerView: UIView = {
        let v = UIView()
        v.backgroundColor = .black
        v.clipsToBounds = true
        return v
    }()

    private let playerLayer = AVPlayerLayer()
    private var cancellables = Set<AnyCancellable>()
    private var osdHideTask: Task<Void, Never>?

    // MARK: - Idle Splash View

    private let idleContainer: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let idleIconView: UIImageView = {
        let iv = UIImageView(image: UIImage(systemName: "play.tv.fill"))
        iv.tintColor = UIColor.systemCyan
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let idleTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "VeloTV"
        label.font = .systemFont(ofSize: 26, weight: .bold)
        label.textColor = .white
        return label
    }()

    private let idleSubtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Tap Channels or Apps to start watching"
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = UIColor(white: 0.78, alpha: 1)
        label.textAlignment = .center
        label.numberOfLines = 2
        return label
    }()

    private let parkedBadgeLabel: UILabel = {
        let label = UILabel()
        label.text = "  PARKED VIEWING ONLY  "
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = UIColor.systemYellow
        label.backgroundColor = UIColor.systemYellow.withAlphaComponent(0.14)
        label.layer.cornerRadius = 8
        label.layer.masksToBounds = true
        label.layer.borderWidth = 1
        label.layer.borderColor = UIColor.systemYellow.withAlphaComponent(0.4).cgColor
        return label
    }()

    // MARK: - OSD Overlay Banner

    private let osdCard: UIVisualEffectView = {
        let blur = UIBlurEffect(style: .systemThickMaterialDark)
        let view = UIVisualEffectView(effect: blur)
        view.layer.cornerRadius = 14
        view.layer.masksToBounds = true
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        view.alpha = 0
        view.isHidden = true
        return view
    }()

    private let osdLogoView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFit
        iv.layer.cornerRadius = 8
        iv.clipsToBounds = true
        iv.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let osdTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .bold)
        label.textColor = .white
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    private let osdSubtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = UIColor(white: 0.82, alpha: 1)
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    private let liveBadge: UILabel = {
        let label = UILabel()
        label.text = " LIVE "
        label.font = .systemFont(ofSize: 11, weight: .heavy)
        label.textColor = .white
        label.backgroundColor = UIColor.systemRed
        label.layer.cornerRadius = 5
        label.layer.masksToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()

    private let aspectBadge: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = UIColor(white: 0.9, alpha: 1)
        label.backgroundColor = UIColor.white.withAlphaComponent(0.15)
        label.layer.cornerRadius = 5
        label.layer.masksToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()

    private let progressView: UIProgressView = {
        let pv = UIProgressView(progressViewStyle: .bar)
        pv.progressTintColor = .systemCyan
        pv.trackTintColor = UIColor.white.withAlphaComponent(0.2)
        pv.layer.cornerRadius = 2
        pv.clipsToBounds = true
        return pv
    }()

    // MARK: - Status / Buffering Pill

    private let statusPill: UIVisualEffectView = {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterialDark))
        view.layer.cornerRadius = 18
        view.layer.masksToBounds = true
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        return view
    }()

    private let statusSpinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.color = .white
        spinner.translatesAutoresizingMaskIntoConstraints = false
        return spinner
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = .white
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        view.addSubview(videoContainerView)

        playerLayer.player = playerManager.player
        playerLayer.videoGravity = playerManager.videoGravity
        playerLayer.backgroundColor = UIColor.black.cgColor
        videoContainerView.layer.addSublayer(playerLayer)

        setupIdleSplash()
        setupOSDOverlay()
        setupStatusPill()
        bindState()
        layoutVideoContainer()
        syncWebViewAttachment(isProjected: webAppsManager.isProjectedToCarPlay)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutVideoContainer()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        layoutVideoContainer()
    }

    // MARK: - Video Container Layout (CarPlay Dock Offset Support)

    private func layoutVideoContainer() {
        let bounds = view.bounds
        let targetFrame: CGRect

        if store.avoidCarPlayDock {
            // Respect only the horizontal CarPlay sidebar dock insets (left on LHD, right on RHD)
            // so the video starts cleanly after the dock without shifting vertically when the top bar auto-hides.
            let leftInset = view.safeAreaInsets.left
            let rightInset = view.safeAreaInsets.right
            let width = max(1, bounds.width - leftInset - rightInset)
            targetFrame = CGRect(x: leftInset, y: 0, width: width, height: bounds.height)
        } else {
            targetFrame = bounds
        }

        if videoContainerView.frame != targetFrame {
            videoContainerView.frame = targetFrame
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = videoContainerView.bounds
        CATransaction.commit()

        if webAppsManager.isProjectedToCarPlay,
           let wv = webAppsManager.loadedWebViewIfAny,
           wv.superview === videoContainerView {
            wv.frame = videoContainerView.bounds
        }
    }

    // MARK: - Public Controls

    func flashOSD(customMessage: String? = nil) {
        if let customMessage {
            osdTitleLabel.text = customMessage
            osdSubtitleLabel.text = store.avoidCarPlayDock ? "Video starts after CarPlay dock" : "Edge-to-edge full screen"
            liveBadge.isHidden = true
            progressView.isHidden = true
            osdLogoView.image = UIImage(systemName: "rectangle.inset.filled")
            osdLogoView.tintColor = .systemCyan
        } else if webAppsManager.isProjectedToCarPlay {
            osdTitleLabel.text = webAppsManager.currentTitle.nilIfBlank ?? "Web App"
            osdSubtitleLabel.text = webAppsManager.currentURLString
            liveBadge.isHidden = true
            progressView.isHidden = true
            aspectBadge.text = webAppsManager.isVideoZoomed ? " ZOOM " : " WEB "
            osdLogoView.image = UIImage(systemName: "globe")
            osdLogoView.tintColor = .systemCyan
        } else if playerManager.currentItem == nil {
            return
        }

        osdHideTask?.cancel()
        osdCard.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.osdCard.alpha = 1
        }
        osdHideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4.0))
            guard !Task.isCancelled, let self else { return }
            UIView.animate(withDuration: 0.3, animations: {
                self.osdCard.alpha = 0
            }, completion: { finished in
                if finished && self.osdCard.alpha == 0 {
                    // Fully hide when faded out so CarPlay compositor stays on its hardware fast-path.
                    self.osdCard.isHidden = true
                }
            })
        }
    }

    // MARK: - WebView Attachment

    private func syncWebViewAttachment(isProjected: Bool) {
        if isProjected {
            let wv = webAppsManager.webView
            playerLayer.isHidden = true
            idleContainer.isHidden = true
            statusPill.isHidden = true
            if wv.superview !== videoContainerView {
                wv.removeFromSuperview()
                wv.translatesAutoresizingMaskIntoConstraints = true
                wv.frame = videoContainerView.bounds
                wv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                videoContainerView.insertSubview(wv, at: 0)
            }
            wv.frame = videoContainerView.bounds
            flashOSD()
        } else {
            if let wv = webAppsManager.loadedWebViewIfAny, wv.superview === videoContainerView {
                wv.removeFromSuperview()
            }
            playerLayer.isHidden = false
            updateForCurrentItem(playerManager.currentItem)
        }
    }

    // MARK: - Layout Setup

    private func setupIdleSplash() {
        idleContainer.addArrangedSubview(idleIconView)
        idleContainer.addArrangedSubview(idleTitleLabel)
        idleContainer.addArrangedSubview(idleSubtitleLabel)
        idleContainer.addArrangedSubview(parkedBadgeLabel)
        videoContainerView.addSubview(idleContainer)

        NSLayoutConstraint.activate([
            idleIconView.widthAnchor.constraint(equalToConstant: 54),
            idleIconView.heightAnchor.constraint(equalToConstant: 54),
            idleContainer.centerXAnchor.constraint(equalTo: videoContainerView.centerXAnchor),
            idleContainer.centerYAnchor.constraint(equalTo: videoContainerView.centerYAnchor),
            idleContainer.leadingAnchor.constraint(greaterThanOrEqualTo: videoContainerView.leadingAnchor, constant: 20),
            idleContainer.trailingAnchor.constraint(lessThanOrEqualTo: videoContainerView.trailingAnchor, constant: -20)
        ])
    }

    private func setupOSDOverlay() {
        videoContainerView.addSubview(osdCard)

        let titleRow = UIStackView(arrangedSubviews: [liveBadge, osdTitleLabel, aspectBadge])
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 8

        let textStack = UIStackView(arrangedSubviews: [titleRow, osdSubtitleLabel, progressView])
        textStack.axis = .vertical
        textStack.spacing = 4

        let mainRow = UIStackView(arrangedSubviews: [osdLogoView, textStack])
        mainRow.axis = .horizontal
        mainRow.alignment = .center
        mainRow.spacing = 12
        mainRow.translatesAutoresizingMaskIntoConstraints = false

        osdCard.contentView.addSubview(mainRow)

        NSLayoutConstraint.activate([
            osdLogoView.widthAnchor.constraint(equalToConstant: 44),
            osdLogoView.heightAnchor.constraint(equalToConstant: 44),
            progressView.heightAnchor.constraint(equalToConstant: 3),

            mainRow.topAnchor.constraint(equalTo: osdCard.contentView.topAnchor, constant: 10),
            mainRow.bottomAnchor.constraint(equalTo: osdCard.contentView.bottomAnchor, constant: -10),
            mainRow.leadingAnchor.constraint(equalTo: osdCard.contentView.leadingAnchor, constant: 12),
            mainRow.trailingAnchor.constraint(equalTo: osdCard.contentView.trailingAnchor, constant: -12),

            osdCard.leadingAnchor.constraint(equalTo: videoContainerView.leadingAnchor, constant: 14),
            osdCard.trailingAnchor.constraint(lessThanOrEqualTo: videoContainerView.trailingAnchor, constant: -76),
            osdCard.bottomAnchor.constraint(equalTo: videoContainerView.bottomAnchor, constant: -14)
        ])
    }

    private func setupStatusPill() {
        videoContainerView.addSubview(statusPill)
        let stack = UIStackView(arrangedSubviews: [statusSpinner, statusLabel])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        statusPill.contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: statusPill.contentView.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: statusPill.contentView.bottomAnchor, constant: -8),
            stack.leadingAnchor.constraint(equalTo: statusPill.contentView.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: statusPill.contentView.trailingAnchor, constant: -14),

            statusPill.centerXAnchor.constraint(equalTo: videoContainerView.centerXAnchor),
            statusPill.centerYAnchor.constraint(equalTo: videoContainerView.centerYAnchor),
            statusPill.widthAnchor.constraint(lessThanOrEqualTo: videoContainerView.widthAnchor, multiplier: 0.8)
        ])
    }

    // MARK: - Bindings

    private func bindState() {
        playerManager.$currentItem
            .receive(on: RunLoop.main)
            .sink { [weak self] item in
                guard let self, !self.webAppsManager.isProjectedToCarPlay else { return }
                self.updateForCurrentItem(item)
            }
            .store(in: &cancellables)

        playerManager.$status
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                guard let self, !self.webAppsManager.isProjectedToCarPlay else { return }
                self.updateForStatus(status)
            }
            .store(in: &cancellables)

        playerManager.$videoGravity
            .receive(on: RunLoop.main)
            .sink { [weak self] gravity in
                guard let self else { return }
                self.playerLayer.videoGravity = gravity
                self.aspectBadge.text = (gravity == .resizeAspectFill) ? " FILL " : " FIT "
                if self.playerManager.currentItem != nil && !self.webAppsManager.isProjectedToCarPlay {
                    self.flashOSD()
                }
            }
            .store(in: &cancellables)

        playerManager.$currentEPG
            .receive(on: RunLoop.main)
            .sink { [weak self] epg in
                guard let self, !self.webAppsManager.isProjectedToCarPlay, let item = self.playerManager.currentItem else { return }
                if let epg {
                    self.osdSubtitleLabel.text = "\(epg.title) • \(epg.timeRangeText)"
                    self.progressView.isHidden = false
                    self.progressView.progress = Float(epg.progress)
                } else {
                    self.osdSubtitleLabel.text = item.subtitle ?? item.categoryName
                    self.progressView.isHidden = item.isLive
                }
            }
            .store(in: &cancellables)

        playerManager.$currentTimeSeconds
            .receive(on: RunLoop.main)
            .sink { [weak self] sec in
                guard let self, !self.webAppsManager.isProjectedToCarPlay, let item = self.playerManager.currentItem, !item.isLive else { return }
                let dur = self.playerManager.durationSeconds
                if dur > 1 {
                    self.progressView.isHidden = false
                    self.progressView.progress = Float(min(max(sec / dur, 0), 1))
                }
            }
            .store(in: &cancellables)

        store.$catalog
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshIdleSubtitle()
            }
            .store(in: &cancellables)

        store.$avoidCarPlayDock
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                UIView.animate(withDuration: 0.2) {
                    self.layoutVideoContainer()
                }
                self.flashOSD(customMessage: self.store.avoidCarPlayDock ? "Dock Clear Layout" : "Edge-to-Edge Full Screen")
            }
            .store(in: &cancellables)

        webAppsManager.$isProjectedToCarPlay
            .receive(on: RunLoop.main)
            .sink { [weak self] projected in
                self?.syncWebViewAttachment(isProjected: projected)
            }
            .store(in: &cancellables)
    }

    private func refreshIdleSubtitle() {
        let cat = store.catalog
        if let profile = store.activeProfile {
            idleSubtitleLabel.text = "\(profile.name) • \(cat.liveChannels.count) Live • \(cat.movies.count) Movies • \(cat.series.count) Series"
        } else {
            idleSubtitleLabel.text = "Tap Apps for YouTube/Web, or add an Xtream playlist on iPhone"
        }
    }

    private func updateForCurrentItem(_ item: MediaItem?) {
        guard let item else {
            idleContainer.isHidden = false
            osdCard.alpha = 0
            osdCard.isHidden = true
            statusPill.isHidden = true
            refreshIdleSubtitle()
            return
        }

        idleContainer.isHidden = true
        osdTitleLabel.text = item.title
        liveBadge.isHidden = !item.isLive
        aspectBadge.text = (playerManager.videoGravity == .resizeAspectFill) ? " FILL " : " FIT "

        if let epg = playerManager.currentEPG {
            osdSubtitleLabel.text = "\(epg.title) • \(epg.timeRangeText)"
            progressView.isHidden = false
            progressView.progress = Float(epg.progress)
        } else {
            osdSubtitleLabel.text = item.subtitle ?? item.categoryName
            progressView.isHidden = item.isLive
        }

        osdLogoView.image = UIImage(systemName: item.isLive ? "tv.fill" : "film.fill")
        osdLogoView.tintColor = .systemCyan

        if let logoURL = item.logoURL {
            let itemID = item.id
            Task {
                if let img = await ImageCache.shared.image(for: logoURL, targetSize: CGSize(width: 44, height: 44), scale: 2) {
                    guard self.playerManager.currentItem?.id == itemID else { return }
                    self.osdLogoView.image = img
                }
            }
        }

        flashOSD()
    }

    private func updateForStatus(_ status: PlaybackStatus) {
        switch status {
        case .loading, .buffering:
            statusPill.isHidden = false
            statusSpinner.isHidden = false
            statusSpinner.startAnimating()
            statusLabel.text = status.displayText
            statusLabel.textColor = .white

        case .failed(let message):
            statusPill.isHidden = false
            statusSpinner.stopAnimating()
            statusSpinner.isHidden = true
            statusLabel.text = message
            statusLabel.textColor = .systemOrange

        case .paused:
            statusPill.isHidden = false
            statusSpinner.stopAnimating()
            statusSpinner.isHidden = true
            statusLabel.text = "Paused"
            statusLabel.textColor = .white
            flashOSD()

        case .playing, .idle:
            statusPill.isHidden = true
            statusSpinner.stopAnimating()
        }
    }
}
