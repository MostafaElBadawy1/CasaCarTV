import UIKit

/// Text on the car screen. `badge` gives it a filled, padded background.
final class CarPlayLabel: UILabel {
    private let padding: UIEdgeInsets

    init(size: CGFloat, weight: UIFont.Weight, color: UIColor = CarPlayPalette.text, lines: Int = 1, badge: UIColor? = nil) {
        padding = badge == nil ? .zero : UIEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)
        super.init(frame: .zero)
        font = .systemFont(ofSize: size, weight: weight)
        textColor = color
        numberOfLines = lines
        guard let badge else { return }
        backgroundColor = badge
        layer.cornerRadius = 5
        layer.masksToBounds = true
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func drawText(in rect: CGRect) { super.drawText(in: rect.inset(by: padding)) }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + padding.left + padding.right, height: size.height + padding.top + padding.bottom)
    }
}
