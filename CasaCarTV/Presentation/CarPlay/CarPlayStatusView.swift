import UIKit

/// Loading, paused and error messages in the middle of the car screen.
final class CarPlayStatusView: UIVisualEffectView {
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let label = CarPlayLabel(size: 14, weight: .semibold, lines: 2)

    init() {
        super.init(effect: UIBlurEffect(style: .systemChromeMaterialDark))
        layer.cornerRadius = 12
        layer.masksToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true
        spinner.color = CarPlayPalette.text
        let row = UIStackView(arrangedSubviews: [spinner, label])
        row.alignment = .center
        row.spacing = 8
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func update(_ status: PlaybackStatus) {
        switch status {
        case .loading, .buffering: show(status.displayText, isBusy: true)
        case .failed(let message): show(message, isBusy: false)
        case .paused: show("Paused", isBusy: false)
        case .playing, .idle: isHidden = true
        }
    }

    private func show(_ text: String, isBusy: Bool) {
        isHidden = false
        label.text = text
        if isBusy { spinner.startAnimating() } else { spinner.stopAnimating() }
    }
}
