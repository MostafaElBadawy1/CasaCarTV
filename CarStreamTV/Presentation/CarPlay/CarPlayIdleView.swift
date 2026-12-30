import UIKit

/// Shown on the car screen when nothing is playing.
final class CarPlayIdleView: UIStackView {
    private let detailLabel = CarPlayLabel(size: 15, weight: .medium, color: CarPlayPalette.secondaryText, lines: 2)

    var detail: String? {
        get { detailLabel.text }
        set { detailLabel.text = newValue }
    }

    init() {
        super.init(frame: .zero)
        axis = .vertical
        alignment = .center
        spacing = 8
        translatesAutoresizingMaskIntoConstraints = false

        let title = CarPlayLabel(size: 26, weight: .bold)
        title.text = "CasaCarTV"
        detailLabel.textAlignment = .center
        let parked = CarPlayLabel(size: 12, weight: .semibold, color: CarPlayPalette.onAccent, badge: CarPlayPalette.accent)
        parked.text = "Watch only while parked"
        [title, detailLabel, parked].forEach(addArrangedSubview)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Not created from a storyboard") }
}
