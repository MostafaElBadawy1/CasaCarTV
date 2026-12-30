import UIKit

/// The card that briefly names what's on the car screen.
final class CarPlayInfoBanner: UIVisualEffectView {
    struct Content {
        var title: String
        var detail: String
        var symbol: String
        var badge: String?
        var isLive = false
        var progress: Double?
    }

    private static let visibleSeconds = 4.0

    private let logo = UIImageView()
    private let titleLabel = CarPlayLabel(size: 17, weight: .bold)
    private let detailLabel = CarPlayLabel(size: 13, weight: .medium, color: CarPlayPalette.secondaryText)
    private let liveBadge = CarPlayLabel(size: 11, weight: .heavy, badge: CarPlayPalette.live)
    private let modeBadge = CarPlayLabel(size: 11, weight: .semibold, badge: UIColor.white.withAlphaComponent(0.16))
    private let progressBar = UIProgressView(progressViewStyle: .bar)
    private var hideTask: Task<Void, Never>?

    init() {
        super.init(effect: UIBlurEffect(style: .systemThickMaterialDark))
        layer.cornerRadius = 12
        layer.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        alpha = 0
        isHidden = true
        liveBadge.text = "LIVE"
        logo.contentMode = .scaleAspectFit
        logo.tintColor = CarPlayPalette.accent
        progressBar.progressTintColor = CarPlayPalette.accent
        progressBar.trackTintColor = UIColor.white.withAlphaComponent(0.2)
        layoutContent()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func update(_ content: Content) {
        titleLabel.text = content.title
        detailLabel.text = content.detail
        logo.image = UIImage(systemName: content.symbol)
        modeBadge.text = content.badge
        modeBadge.isHidden = content.badge == nil
        liveBadge.isHidden = !content.isLive
        setProgress(content.progress)
    }

    func setProgress(_ progress: Double?) {
        progressBar.isHidden = progress == nil
        progressBar.progress = Float(min(max(progress ?? 0, 0), 1))
    }

    func setLogo(_ image: UIImage) { logo.image = image }

    /// Fades in, waits, then fades out and hides fully so the video keeps its fast hardware path.
    func flash() {
        hideTask?.cancel()
        isHidden = false
        UIView.animate(withDuration: 0.2) { self.alpha = 1 }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.visibleSeconds))
            guard !Task.isCancelled else { return }
            self?.fadeOut()
        }
    }

    func hideNow() {
        hideTask?.cancel()
        alpha = 0
        isHidden = true
    }

    private func fadeOut() {
        UIView.animate(withDuration: 0.3, animations: { self.alpha = 0 }, completion: { _ in
            self.isHidden = self.alpha == 0
        })
    }

    private func layoutContent() {
        let titleRow = UIStackView(arrangedSubviews: [liveBadge, titleLabel, modeBadge])
        titleRow.alignment = .center
        titleRow.spacing = 8
        let text = UIStackView(arrangedSubviews: [titleRow, detailLabel, progressBar])
        text.axis = .vertical
        text.spacing = 4
        let row = UIStackView(arrangedSubviews: [logo, text])
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            logo.widthAnchor.constraint(equalToConstant: 44),
            logo.heightAnchor.constraint(equalToConstant: 44),
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        ])
    }
}
